-- BULLY MODERN for PS Vita - the people around Jimmy: who is a rival, what the cliques think of him, who greets him when they meet,
-- and when somebody has time. The same as circle.lua on the PC. Friendship itself is in more.lua, the messages in phone.lua.
-- Kept: the fourth place of each friend (199 + 4 * n): times hit lately, + 100 while a rival. Going steady stays as innocent as in more.lua.
CIRCLE = {}
local try, yes, num, is = BM.try, BM.yes, BM.num, BM.is
local get, set = LIFE.get, LIFE.set
local T = {t = 0, greet = {}, taunt = {}, bands = {}}
local JIMMY, NOBODY = 13, 19

-- the game's own cliques, and who of Jimmy's contacts belongs to which (6 = no clique), in the order of SOCIAL.PEOPLE
CIRCLE.CLIQUES = {{1, "Nerds"}, {2, "Jocks"}, {3, "Townies"}, {4, "Greasers"}, {5, "Preppies"}, {11, "Bullies"}}
local CLIQUE = {6, 11, 3, 1, 4, 5, 2, 5, 2, 1, 4, 11, 1, 2, 4, 3}
local BANDS = {{75, "Respected"}, {55, "Liked"}, {40, "Neutral"}, {20, "Disliked"}, {0, "Hated"}}
function CIRCLE.cliqueOf(p) return CLIQUE[p.n] or 6 end
function CIRCLE.cliqueName(f) for _, c in ipairs(CIRCLE.CLIQUES) do if c[1] == f then return c[2] end end return "No clique" end
function CIRCLE.respect(f) return math.max(0, math.min(100, num(GetFactionRespect, f) or 50)) end
local function bandAt(r) for i, b in ipairs(BANDS) do if r >= b[1] then return i end end return table.getn(BANDS) end
function CIRCLE.band(r) return BANDS[bandAt(r)][2] end
local function nudge(f, n) if f ~= 6 then try(SetFactionRespect, f, math.max(0, math.min(100, CIRCLE.respect(f) + n))) end end
-- how fast somebody warms to Jimmy: a quarter slower when his clique hates him, a quarter faster when it respects him
function CIRCLE.warmth(p)
	local f = CIRCLE.cliqueOf(p)
	if f == 6 then return 1 end
	return 0.75 + CIRCLE.respect(f) / 200
end
local function any(t) return t[math.random(table.getn(t))] end
local function say(p, text, kind) UI.toast(p[1], text, kind or "phone") end
local function on() return BM.S.circle_rivals ~= false end
local function steady(p) return SOCIAL.env.partner() == p end

-- ============================================================ time: class, and an hour or so with their own friends
local function clock() local h, m = ClockGet() return (h or 12) + (m or 0) / 60 end
local function inClass(t) return (t >= 9 and t < 11.5) or (t >= 13 and t < 15.5) end
-- nil = free; else what they say, and a short word for the menu
function CIRCLE.away(p)
	local t = clock()
	if CIRCLE.cliqueOf(p) ~= 3 and inClass(t) then return "I'm in class right now. Text you after!", "In class" end -- townies don't go to school
	local seed = math.mod(get(101, 1) * 7 + p.n * 13, 11)
	if seed >= 8 then return end -- a free day
	local from = 15.5 + math.mod(seed, 5)
	if t >= from and t < from + (steady(p) and 1 or 1.5) then return "I'm out with my friends right now. Later, okay?", "With friends" end
end

-- ============================================================ rivals
local function hits(p) return math.mod(get(p.at + 3, 0), 100) end
function CIRCLE.rival(p) return get(p.at + 3, 0) >= 100 end
-- more.lua: Jimmy hit a friend
function CIRCLE.hit(p)
	if CIRCLE.rival(p) or steady(p) then return end
	local n = math.min(99, hits(p) + 1)
	set(p.at + 3, n)
	if on() and SOCIAL.like(p) <= 10 and n >= 3 then
		set(p.at + 3, 100)
		nudge(CIRCLE.cliqueOf(p), -5)
		UI.toast(p[1] .. " is your rival now", "A present can still make it right", "bad")
	end
end
-- what a rival says instead of yes; nil when he isn't one
function CIRCLE.refuse(p)
	if CIRCLE.rival(p) then return any({"Get lost, Hopkins.", "After what you did? No way.", "Talk to me when you've said sorry. With a present."}) end
end
-- more.lua: not now. A rival, or somebody in class or out with their own friends; true when said so
function CIRCLE.busy(p, invited)
	local no = CIRCLE.refuse(p) or not invited and CIRCLE.away(p)
	if no then UI.toast(p[1], no, CIRCLE.rival(p) and "bad" or "phone") return true end
	return false
end
-- more.lua, after a good outing
function CIRCLE.outing(p) nudge(CIRCLE.cliqueOf(p), 2) end

-- ============================================================ meeting them around school and town
local STEADY_HI = {"Hey, you! I was hoping I'd run into you.", "There you are! Walk with me for a bit?", "Hi, Jimmy! Don't forget, we're hanging out soon.",
	"Everybody's looking at us. Let them look.", "I saved you a seat at lunch. Where were you?", "You look like you got into trouble again."}
local FRIEND_HI = {"Hey, Jimmy!", "What's up, Hopkins?", "Oh, hi! Good to see you.", "Jimmy! Over here!", "Staying out of trouble?"}
local RIVAL_HI = {"Well, look who it is.", "You've got some nerve showing your face here.", "Keep walking, Hopkins.", "You and me. Right now."}
local function free() return BM.free() and not BM.busy and not is(MissionActive) and not UI.open end
local function meet(now, q, p)
	local out, n = SOCIAL.outing(), p.n
	if out and out.ped == q then return end
	if steady(p) then
		-- always on Jimmy's side, whatever the clique thinks of him right now
		try(PedSetPedToTypeAttitude, q, JIMMY, 4)
		if num(PedGetTargetPed, q) == BM.me and yes(PedIsInCombat, q) then try(PedClearObjectives, q) end
		if now > (T.greet[n] or 0) then T.greet[n] = now + 240000 say(p, any(STEADY_HI)) end
	elseif CIRCLE.rival(p) then
		if not on() or now < (T.taunt[n] or 0) or is(PlayerIsInAnyVehicle) then return end
		T.taunt[n] = now + 480000
		say(p, any(RIVAL_HI), "bad")
		if math.random(100) <= 50 then
			try(PedSetPedToTypeAttitude, q, JIMMY, 0)
			try(PedAttack, q, BM.me, 3)
		end
	elseif SOCIAL.like(p) >= 30 then
		try(PedSetPedToTypeAttitude, q, JIMMY, 4)
		if now > (T.greet[n] or 0) then
			T.greet[n] = now + 600000
			say(p, any(FRIEND_HI))
			if SOCIAL.today(p, "met") then SOCIAL.change(p, 1) end -- seeing each other counts too, once a day
		end
	end
end
local function scan(now)
	if not free() then return end
	local x, y, z = PlayerGetPosXYZ()
	local t = {PedFindInAreaXYZ(x, y, z, 7)}
	table.remove(t, 1)
	for _, q in ipairs(t) do
		if q ~= BM.me and yes(PedIsValid, q) and not yes(PedIsDead, q) then
			for _, p in ipairs(SOCIAL.PEOPLE) do if yes(PedIsModel, q, p[2]) then meet(now, q, p) break end end
		end
	end
end

-- ============================================================ messages: the steady one's mornings and evenings, rivals, the cliques
-- phone.lua keeps a message by number: 30-33 morning, 34-37 night, 38-41 a rival, 50-79 a clique (6 cliques, 5 steps)
local WORDS = {"Morning! See you at school.", "Good luck in class today!", "Breakfast was gross. Lunch together?", "Don't be late for class, okay?",
	"Night, Jimmy. Today was fun.", "Sleep well. See you tomorrow!", "Thanks for today. Really.", "Don't stay up too late!",
	"Watch your back, Hopkins.", "Everybody knows what you did.", "Don't think I forgot.", "You'd better stay out of my way."}
function CIRCLE.text(id)
	if id >= 30 and id < 42 then return WORDS[id - 29] end
	if id >= 50 and id < 80 then
		local c, b = math.floor((id - 50) / 5) + 1, math.mod(id - 50, 5) + 1
		return "Word is, the " .. CIRCLE.CLIQUES[c][2] .. " think you're " .. string.lower(BANDS[b][2]) .. " now."
	end
end
local function texts(now)
	local t, p = clock(), SOCIAL.env.partner()
	if p then
		if t >= 7 and t < 9 and SOCIAL.today(p, "morning") then PHONE.receive(p.n, 29 + math.random(4)) return end
		if t >= 21 and t < 23 and SOCIAL.today(p, "night") then PHONE.receive(p.n, 33 + math.random(4)) return end
	end
	if on() and now > (T.nextTaunt or now + 1) then
		T.nextTaunt = now + math.random(300000, 600000)
		for _, q in ipairs(SOCIAL.PEOPLE) do
			if CIRCLE.rival(q) and math.random(100) <= 30 and SOCIAL.today(q, "taunt") then PHONE.receive(q.n, 37 + math.random(4)) return end
		end
	end
	T.nextTaunt = T.nextTaunt or now + 300000
end
-- the cliques: a word from somebody in it when their opinion of Jimmy moves a step (from what is seen in this session)
local function cliques()
	for i, c in ipairs(CIRCLE.CLIQUES) do
		local b, was = bandAt(CIRCLE.respect(c[1])), T.bands[i]
		T.bands[i] = b
		if was and was ~= b then
			local from = NOBODY
			for _, p in ipairs(SOCIAL.PEOPLE) do if CLIQUE[p.n] == c[1] and SOCIAL.like(p) >= 10 and not CIRCLE.rival(p) then from = p.n break end end
			PHONE.receive(from, 50 + (i - 1) * 5 + b - 1)
			return
		end
	end
end

-- ============================================================ the Cliques page (Friends)
UI.page("cliques", "CLIQUES", function()
	local items = {}
	for _, c in ipairs(CIRCLE.CLIQUES) do
		local f, name = c[1], c[2]
		local who = {}
		for _, p in ipairs(SOCIAL.PEOPLE) do if CLIQUE[p.n] == f then table.insert(who, p[1]) end end
		table.insert(items, {name, nil, function() return CIRCLE.band(CIRCLE.respect(f)) end,
			side = function() return {{"Respect", CIRCLE.band(CIRCLE.respect(f)), CIRCLE.respect(f)}, {"Your contacts", table.concat(who, ", ")}} end})
	end
	table.insert(items, UI.toggle("Rivals pick fights", "circle_rivals"))
	return items
end)

function CIRCLE.update(now)
	if not UI.loaded then return end
	if T.last and now < T.last - 1000 then T = {t = 0, greet = {}, taunt = {}, bands = {}} end -- another save
	T.last = now
	if now < T.t and T.t - now < 2000 then return end
	T.t = now + 1000
	scan(now)
	for _, p in ipairs(SOCIAL.PEOPLE) do if CIRCLE.rival(p) and SOCIAL.like(p) >= 25 then -- a present made it right
		set(p.at + 3, 0)
		nudge(CIRCLE.cliqueOf(p), 3)
		say(p, "Okay. We're good again.", "gold")
	end end
	if now > (T.msgT or 0) or T.msgT - now > 20000 then
		T.msgT = now + 10000
		if free() then texts(now) cliques() end
	end
end
