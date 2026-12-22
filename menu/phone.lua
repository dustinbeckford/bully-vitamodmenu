-- BULLY MODERN for PS Vita - Jimmy's phone: a short press of D-pad Up opens it. Messages, contacts, jobs, garage, map and camera, and calls
-- that come while he walks around. The plugin draws it as a real one (overlay/phone.h), and he can walk while he looks at it. With an older
-- plugin it is the menu with tabs of its own, and a call is the line at the bottom. D-pad Up = answer, yes. D-pad Down = ignore, no. Neither is held, so both keep their other meaning.
-- Kept by the plugin: 620-639 messages, the newest first: who * 1000 + text * 10 + 1 while it is new, or + 2 when Jimmy wrote it.
PHONE = {}
local try, num, is, notify, send, down = BM.try, BM.num, BM.is, BM.notify, BM.send, BM.down
local get, set = LIFE.get, LIFE.set
local UP, DOWN, TAP = 2, 3, 350
local FIRST, MOST = 620, 20
PHONE.CALLS = {"Off", "Now and then", "Often"}
local EVERY = {["Now and then"] = {480000, 840000}, Often = {150000, 300000}}
local COURIER, CLUBMAN, NOBODY = 17, 18, 19
local OTHERS = {[COURIER] = "Courier office", [CLUBMAN] = "Fight club", [NOBODY] = "Unknown number"}
-- never change a number: messages are kept by it. 1-8: answers to a message Jimmy wrote
local INVITE, MISSED, WORK, BOUT = 21, 22, 23, 24
local TEXTS = {"Hey! Nothing much going on here.", "Did you see what happened in class?", "Stay out of trouble, Hopkins.", "We should do something soon!",
	"Gary is up to something again, I'm telling you.", "Crabblesnitch was looking for you.", "The food today... don't ask.", "Thanks for writing. Made my day.",
	"Prefects at the gate. Take the long way round.", "Somebody put a stink bomb in my locker. Was that you?", "Did you do the homework? Asking for a friend.",
	"I found a shortcut to town. I'll show you some time.", "Don't go near the cafeteria today. Trust me.", "Burton made us run laps for an hour. I hate him.",
	"Heard you were in a fight again. Did you win?", "Is there really a monster in the basement?",
	[MISSED] = "You missed my call.", [WORK] = "We tried to call you. There is a package waiting, and it pays double.", [BOUT] = "You didn't pick up. Scared? The warehouse is open."}
local HELLO = {"Jimmy! What's up?", "Oh, hey Hopkins.", "Hello? Ah, it's you!", "Make it quick, I'm in the library."}
local STORY = {"I was just thinking how boring it is here today.", "You won't believe who fell into the pool today.", "They're serving the green stuff for dinner again.",
	"Somebody let the rats out in the lab. Everyone was on the tables!", "I got detention. For laughing. Can you believe it?", "I saw a prefect trip over his own feet. Best day ever."}

local WRITES = {"Hey, what's up?", "Anything going on today?", "Bored. You?", "Still alive over there?", "Did I miss anything?", "Let's do something soon."}
PHONE.WALLS = {"Sunset", "Night", "Day", "Colour"}

local function drawn() -- can the plugin draw the phone? Asked only until it is there to answer
	if PHONE.can == nil and UI.online() then
		local ok, s = pcall(string.format, "BM?p", 0)
		PHONE.can = ok and s == "1"
	end
	return PHONE.can
end
local P = {at = {}, queue = {}}
local C -- the call: who, name, phase (dial, ring, talk, ask), lines, i = line, t = since, ask, yes, no, missed
local function any(list) return list[math.random(table.getn(list))] end
local function nameOf(who) local p = SOCIAL.PEOPLE[who] return p and p[1] or OTHERS[who] or "Unknown number" end
local function textOf(who, id)
	if id == INVITE and SOCIAL.PEOPLE[who] then return "Want to hang out at the " .. SOCIAL.PEOPLE[who][4] .. "?" end
	return TEXTS[id] or CIRCLE and CIRCLE.text(id) or "..."
end

-- ============================================================ messages
local function message(n)
	local c = get(FIRST - 1 + n, 0)
	if c < 1000 then return nil end
	local who = math.floor(c / 1000)
	local id = math.floor((c - who * 1000) / 10)
	local how = math.mod(c, 10)
	return {n = n, who = who, id = id, new = how == 1, me = how == 2, name = nameOf(who), text = how == 2 and (WRITES[id] or "...") or textOf(who, id)}
end
local function unread() local k = 0 for n = 1, MOST do local m = message(n) if m and m.new then k = k + 1 end end return k end
local function store(who, id, how)
	for n = MOST, 2, -1 do local c = get(FIRST - 2 + n, 0) if c ~= get(FIRST - 1 + n, 0) then set(FIRST - 1 + n, c) end end
	set(FIRST, who * 1000 + id * 10 + how)
	if P.look then P.look = math.min(MOST, P.look + 1) end
end
function PHONE.receive(who, id)
	store(who, id, UI.hand and UI.open and UI.at("chat") and P.with == who and 0 or 1) -- he is reading along
	UI.toast(nameOf(who), textOf(who, id), "phone")
	try(SoundPlay2D, "NavUp")
end
function PHONE.answer(who)
	store(who, math.random(table.getn(WRITES)), 2)
	table.insert(P.queue, {who = who, id = math.random(8), t = GetTimer() + math.random(3000, 7000)})
end
local function remove(n)
	for i = n, MOST - 1 do set(FIRST - 1 + i, get(FIRST + i, 0)) end
	set(FIRST - 1 + MOST, 0)
end

-- ============================================================ calls
function PHONE.busy() return C ~= nil end
local function over() -- the phone goes back into the pocket
	C = nil
	if drawn() then send("A 0") end
end
local function hangUp(line)
	local c = C
	over()
	if line then if drawn() then UI.toast(c.name, line, "phone") else send("I" .. c.name .. "|" .. line) end end
end
local function lost() -- nobody picked up
	local c = C
	over()
	if c.phase == "ring" and c.missed then PHONE.receive(c.who, c.missed) end
end
local PHASE = {ring = 1, dial = 2, talk = 3, ask = 4}
local function draw(now)
	if now < (C.drawT or 0) and C.drawT - now < 1000 then return end
	C.drawT = now + 150
	local line = C.lines[C.i] or "..."
	if drawn() then
		if C.phase == "ask" then line = C.ask elseif C.phase ~= "talk" then line = "" end
		send("A " .. PHASE[C.phase] .. " " .. UI.wall() .. " " .. C.who .. " " .. math.floor(math.max(0, now - C.t) / 1000) .. "|" .. C.name .. "|" .. line)
		return
	end
	if C.phase == "ring" then send("I" .. C.name .. " is calling|D-pad Up: answer        D-pad Down: ignore") return end
	if C.phase == "dial" then send("I" .. C.name .. "|Calling...") return end
	if C.phase == "ask" then send("I" .. C.name .. ": " .. C.ask .. "|D-pad Up: yes        D-pad Down: no") return end
	send("I" .. C.name .. "|" .. line)
end
local function phase(p, now) C.phase, C.t, C.drawT = p, now, 0 end
local function runCall(now, yes, no)
	local age = now - C.t
	if C.phase == "ring" then
		if now > (C.bell or 0) then -- two short rings, then a pause
			C.rings = (C.rings or 0) + 1
			if math.mod(C.rings, 2) == 1 then C.bell = now + 180 else C.bell = now + 1300 end
			try(SoundPlay2D, "ButtonUp")
		end
		if yes then try(SoundPlay2D, "ButtonDown") phase("talk", now)
		elseif no or age > 14000 then lost() return end
	elseif C.phase == "dial" then
		if no then hangUp("Never mind.") return end
		if age > 2500 then phase("talk", now) end
	elseif C.phase == "talk" then
		if age > 3600 or yes and age > 300 then
			C.i = C.i + 1
			if C.lines[C.i] then phase("talk", now) elseif C.ask then phase("ask", now) else hangUp() return end
		end
	elseif C.phase == "ask" then
		if yes then local f = C.yes hangUp() f() return end
		if no or age > 14000 then hangUp(C.no or "Okay. Another time, then.") return end
	end
	draw(now)
end
local function begin(c, now)
	c.i, c.t, c.phase = 1, now, c.phase or "ring"
	c.name = nameOf(c.who)
	C = c
end
local function invitation() local i = SOCIAL.invitation() return i and i.place[1] end
-- called by more.lua when somebody wants to hang out; false: not now, send a message instead
function PHONE.invite(who)
	if BM.S.calls == "Off" or not PHONE.calm(GetTimer()) or math.random(2) == 1 then return false end
	begin({who = who, lines = {any(HELLO)}, ask = "Want to hang out at the " .. invitation() .. "?", yes = SOCIAL.accept, missed = INVITE}, GetTimer())
	return true
end
function PHONE.call(p) -- Jimmy calls somebody
	if C then notify("You're on the phone already") return end
	if is(MissionActive) or BM.busy then notify("Not right now") return end
	if SOCIAL.busy(p) then return end -- a rival, or in class or out with friends: no answer
	UI.close()
	local c = {who = p.n, phase = "dial"}
	if SOCIAL.today(p, "call") then
		if SOCIAL.like(p) < 10 then c.lines = {"Hopkins? Who gave you this number?", "Well... see you around, I guess."}
		else c.lines = {any(HELLO), any(STORY)} end
		SOCIAL.change(p, 2)
		if SOCIAL.like(p) >= 10 and not SOCIAL.did(p, "out") then
			c.ask, c.yes = "Meet at the " .. p[4] .. "?", function() SOCIAL.goOut(p, SOCIAL.favourite(p)) end
		end
	else c.lines = {"We talked already today, Jimmy. See you!"} end
	begin(c, GetTimer())
end
local function friend() -- somebody who likes him enough to get in touch
	local may = {}
	for _, p in ipairs(SOCIAL.PEOPLE) do if SOCIAL.like(p) >= 20 then table.insert(may, p) end end
	if may[1] then return any(may) end
end
local function somebody(now) -- a call, or a message, out of the blue
	local may, foot = {}, not is(PlayerIsInAnyVehicle)
	if not JOBS.label() then table.insert(may, function()
		begin({who = COURIER, lines = {"Courier office. Half of our people are ill."}, ask = "One package, double pay. Are you in?", yes = function() JOBS.start(2) end,
			no = "Pity. We'll ask somebody else.", missed = WORK}, now)
	end) end
	local foe, prize = CLUB.next()
	if foe and foot then table.insert(may, function()
		begin({who = CLUBMAN, lines = {"You know who this is.", "The warehouse is full tonight, and they want to see you."}, ask = foe .. ", for " .. prize .. ". Coming?", yes = CLUB.fight,
			no = "Thought so. Chicken.", missed = BOUT}, now)
	end) end
	local p = friend()
	if p then
		table.insert(may, function() begin({who = p.n, lines = {any(HELLO), any(STORY), "Anyway, got to go. Bye!"}, missed = MISSED}, now) end)
		table.insert(may, function() PHONE.receive(p.n, math.random(9, 16)) end)
	end
	if math.random(4) == 1 then table.insert(may, function()
		begin({who = NOBODY, lines = {"Good day, sir. Is your refrigerator running?", "Then you'd better go and catch it!", "(Somebody laughs. The line goes dead.)"}}, now)
	end) end
	if may[1] then any(may)() end
end

-- ============================================================ every frame
-- trying on clothes, at the barber or at a shop's counter: the game uses the D-pad there. It sets these two itself
local function browsing()
	if AreaGetVisible() == 0 then return false end
	if type(shared) == "table" and (shared.playerShopping or shared.PlayerInClothingManager) then return true end
	return BM.yes(PedIsPlaying, BM.me, "/Global/Ambient/MissionSpec/Clothing", true)
end
local function mayUse() -- indoors too; not in missions, classes and games
	return not is(MissionActive) and not is(MinigameIsActive) and not is(AreaIsLoading) and not BM.busy and not BM.hasJob() and not browsing()
end
local function quietHere() return AreaGetVisible() == 0 and mayUse() end -- others only call outdoors: what they ask for starts there
function PHONE.calm(now)
	return not C and not UI.open and quietHere() and not LOCK.kept() and now - (P.hurt or -99999) > 15000 and not RACE.on() and not SOCIAL.outing()
end
local function tap(b, now, off) -- pressed and let go again quickly
	if off then P.at[b] = down(b) and -1 or nil return false end
	if down(b) then P.at[b] = P.at[b] or now return false end
	local t = P.at[b]
	P.at[b] = nil
	return t and t >= 0 and now - t < TAP
end
local function plan(now)
	local e = EVERY[BM.S.calls] or EVERY["Now and then"]
	P.next = now + math.random(e[1], e[2])
end
function PHONE.open(app)
	if FIGHT then FIGHT.release() end
	if drawn() and mayUse() then UI.show({1, app and PHONE.APPS[app]}, PHONE.HOME) return end
	UI.show(app and {app} or unread() > 0 and {1}, PHONE.TABS)
end
function PHONE.update(now)
	if not UI.loaded then return end
	if P.last and now < P.last - 1000 then if C then over() end P, C = {at = {}, queue = {}}, nil end -- another save
	P.last = now
	local hp = PlayerGetHealth() or 0
	if hp < (P.hp or 0) then
		P.hurt = now
		if UI.open and UI.hand then UI.close() end -- somebody hits him: put it away
	end
	P.hp = hp
	local q = P.queue[1]
	if q and now >= q.t and not C then table.remove(P.queue, 1) PHONE.receive(q.who, q.id) end
	-- L or R held: he is aiming, and Up and Down may be the zoom
	local off = UI.open or down(10) or down(11) or down(12) or down(13)
	local u, d = tap(UP, now, off), tap(DOWN, now, off)
	if C then
		if UI.open or is(MissionActive) or BM.busy or browsing() then lost() return end
		runCall(now, u, d)
		return
	end
	if u and BM.S.phone and mayUse() and not LOCK.kept() then PHONE.open() return end
	if BM.S.calls == "Off" then P.next = nil return end
	if not P.next or P.every ~= BM.S.calls then P.every = BM.S.calls plan(now) end
	if now < P.next then return end
	if PHONE.calm(now) then plan(now) somebody(now) else P.next = now + 20000 end
end

-- ============================================================ its pages
UI.page("inbox", "MESSAGES", function()
	local items = {}
	if UI.hand then -- one line for everybody
		local seen = {}
		for n = 1, MOST do
			local m = message(n)
			if m and not seen[m.who] then
				local e = {m.name, function()
					P.with = m.who
					for i = 1, MOST do local o = message(i) if o and o.who == m.who and o.new then set(FIRST - 1 + i, get(FIRST - 1 + i, 0) - 1) end end
					UI.push("chat")
				end, to = true, who = m.who, sub = (m.me and "You: " or "") .. m.text, badge = function() return seen[m.who].new or 0 end}
				seen[m.who] = e
				table.insert(items, e)
			end
			if m and m.new then seen[m.who].new = 1 end
		end
		if not items[1] then return {UI.info("No messages yet")} end
		table.insert(items, {"Delete all", function() for n = 1, MOST do set(FIRST - 1 + n, 0) end end, sub = "Empties the inbox"})
		return items
	end
	for n = 1, MOST do
		local m = message(n)
		if m then table.insert(items, {(m.me and "To " or "") .. m.name, function()
			P.look = m.n
			if m.new then set(FIRST - 1 + m.n, get(FIRST - 1 + m.n, 0) - 1) end
			UI.push("message")
		end, function() return m.new and "new" or "" end, to = true, d = m.text}) end
	end
	if not items[1] then return {UI.info("No messages yet")} end
	table.insert(items, {"Delete all", function() for n = 1, MOST do set(FIRST - 1 + n, 0) end end, d = "Empties the inbox."})
	return items
end)
UI.page("message", "MESSAGE", function()
	local m = message(P.look or 1)
	if not m then return {UI.info("Deleted")} end
	local items, p = {}, SOCIAL.PEOPLE[m.who]
	local inv = SOCIAL.invitation()
	local function add(label, f) table.insert(items, {label, f, d = m.name .. ": " .. m.text}) end
	if p and inv and inv.p == p then add("Accept", SOCIAL.accept) end
	if p then
		add("Write back", function() SOCIAL.write(p) end)
		add("Call " .. m.name, function() PHONE.call(p) end)
	elseif m.who == COURIER then add("Take a package", function() JOBS.start() end)
	elseif m.who == CLUBMAN then add("Go and fight", CLUB.fight) end
	add("Delete", function() remove(m.n) UI.back() end)
	return items
end)
UI.page("chat", "MESSAGE", function() -- everything to and from one person
	local who = P.with
	local items, p, inv = {}, SOCIAL.PEOPLE[who], SOCIAL.invitation()
	if p and inv and inv.p == p then table.insert(items, {"Accept", SOCIAL.accept}) end
	if p then
		table.insert(items, {"Write back", function() SOCIAL.write(p) end})
		table.insert(items, {"Call " .. p[1], function() PHONE.call(p) end})
		table.insert(items, {"More about " .. p[1], function() SOCIAL.show(p) end, to = true})
	elseif who == COURIER then table.insert(items, {"Take a package", function() JOBS.start() end})
	elseif who == CLUBMAN then table.insert(items, {"Go and fight", CLUB.fight}) end
	table.insert(items, {"Delete", function()
		for i = MOST, 1, -1 do local m = message(i) if m and m.who == who then remove(i) end end
		UI.back()
	end})
	return items
end)
UI.screen("inbox", 4)
UI.screen("friend", 5, function() local p = SOCIAL.who() return p.n, nil, p[1] end)
UI.screen("chat", 3, function()
	local lines = {}
	for i = 1, MOST do
		local m = message(i)
		if m and m.who == P.with and table.getn(lines) < 8 then table.insert(lines, {m.me and 1 or 0, m.text}) end
	end
	return P.with, lines, nameOf(P.with)
end)
UI.page("phonejobs", "JOBS", {{"Courier job", function() JOBS.start() end, JOBS.label}, UI.link("Fight club", "club"), UI.link("Races and drifting", "races"), UI.link("Replay missions", "replay")})
UI.page("profile", "JIMMY", {UI.link("Perks", "perks"), UI.link("Daily challenges", "challenges"), UI.link("Statistics", "stats")}, LIFE.side)
UI.page("phonecam", "CAMERA", {
	UI.toggle("First person", "fp"), UI.pick("Look speed", "fp_speed", FPV.SPEEDS, true), UI.toggle("Up looks down", "fp_invert"),
	UI.pick("Field of view", "fp_fov", FPV.FOVS), UI.pick("Head movement", "fp_head", FPV.HEADS), UI.toggle("Show Jimmy's body", "fp_body"),
	UI.toggle("Also in missions", "fp_mission"), {"Photo mode", PHOTO.start}})
UI.page("phoneset", "PHONE OPTIONS", {
	UI.toggle("Short D-pad Up opens it", "phone", nil, "Anywhere outside of missions and classes. Holding Up still recruits and bribes. Off: open it from the menu."),
	UI.pick("Calls", "calls", PHONE.CALLS), UI.pick("Wallpaper", "wall", PHONE.WALLS),
	{"Ring me now", function()
		UI.close()
		if BM.S.calls == "Off" then notify("Calls are off") return end
		P.next, P.hurt = GetTimer() + 1500, nil
	end, d = "Somebody gets in touch at once. Only outdoors, and not while something else is going on."},
})
PHONE.TABS = {{"MESSAGES", "inbox"}, {"CONTACTS", "friends"}, {"JOBS", "phonejobs"}, {"GARAGE", "garage"}, {"MAP", "map"}, {"CAMERA", "phonecam"}, {"JIMMY", "profile"}, {"OPTIONS", "phoneset"}}
-- the home screen; the order is the one of the pictures in the plugin
local function app(label, name, badge) return {label, function() UI.push(name) end, to = true, badge = badge} end
UI.page("home", "JIMMY", {app("Messages", "inbox", unread), app("Contacts", "friends", function() return SOCIAL.invitation() and 1 or 0 end), app("Map", "map"),
	app("Jobs", "phonejobs"), app("Garage", "garage"), app("Fighting", "fight"), app("Camera", "phonecam"), app("Jimmy", "profile"), app("Settings", "phoneset")})
UI.screen("home", 1, function()
	local title = "Level " .. LIFE.level()
	for n = 1, MOST do
		local m = message(n)
		if m and m.new then return nil, {{m.who, m.name}, {0, m.text}}, title end
	end
	return nil, nil, title
end)
PHONE.HOME = {{"HOME", "home"}, hand = true}
PHONE.APPS = {"inbox", "friends", "phonejobs", "garage", "map", "phonecam", "profile", "phoneset"} -- in the order of PHONE.TABS
function UI.wall() for i, w in ipairs(PHONE.WALLS) do if w == BM.S.wall then return i - 1 end end return 0 end
-- the first tab of the menu: the same apps, for where the short press doesn't work
local APPS = {{"Messages", "What people wrote. Friends also call."}, {"Contacts", "Friends, your crew, and everything you can do with them."},
	{"Jobs", "Courier job, fight club, races and drifting, and missions to play again."}, {"Garage", "Your own vehicles: buy, bring, sell."},
	{"Map", "Fast travel, waypoints and your pins."}, {"Camera", "First person and photo mode."}, {"Jimmy", "Perks, daily challenges and statistics."}, {"Phone options", "Calls, and how the phone opens."}}
local items = {}
for i, a in ipairs(APPS) do
	local n = i
	table.insert(items, {a[1], function() PHONE.open(n) end, n == 1 and function() local k = unread() if k > 0 then return k .. " new" end return "" end or nil, to = true, d = a[2]})
end
UI.page("phone", "PHONE", items)
UI.TEXT["Calls"] = "How often somebody calls. Off: friends send messages instead."
