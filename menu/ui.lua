-- BULLY MODERN for PS Vita - the menu itself: tabs, pages, messages, and settings that are kept.
-- The port never draws script text. So everything goes out as a command, TextPrintString("BM@...", secs, 0), and the bmoverlay
-- plugin draws it (overlay/ui.h). string.format("BM?k", place) asks the plugin for a number that was kept.
-- The mobile game's string library is not Lua's: string.find is a plain substring search and string.format only formats numbers.
-- An entry is {label, action, value}: value() = the text at the right. Also: adj(way) = Left/Right change it, on() = a switch,
-- to = leads to another page, d = what it does (or TEXT[label], see text.lua). Without an action it is only information.
-- On the phone (UI.hand) the same pages go out as screens of it: who, sub and badge of an entry are for that, and UI.screen says what kind a page is.
UI = {open = false, TABS = {}}
BM = {}
local UP, DOWN, LEFT, RIGHT, CROSS, CIRCLE = 2, 3, 0, 1, 7, 8
local VIEW, ROWS = 12, 6 -- rows shown at once (as in ui.h); how far Left and Right jump
local ROOM = {9, 8, 5, 6, 6} -- on the phone: home, a list, a conversation, the inbox, a person
local HOME, CHAT = 1, 3
local PAGES, TEXT = {}, {}
UI.TEXT = TEXT
local stack, tab, cursor, dirty, drawn, kept = {}, 1, 1, true, 0, 0
local shown = {} -- the entries that are on the screen
local held, rep = {}, {}

-- calls a game function safely; returns ok, results...
function BM.try(f, ...)
	if type(f) ~= "function" then return false end
	return pcall(f, unpack(arg))
end
local try = BM.try
function BM.yes(f, ...)
	local ok, v = try(f, unpack(arg))
	return ok and v and v ~= 0
end
function BM.num(f, ...)
	local ok, v = try(f, unpack(arg))
	if ok and type(v) == "number" then return v end
end
-- For calls made every frame. try() and yes() build a table each time ("..." in Lua 5.0), and the game stands still
-- while such leftovers are cleared up; this does not. Only for functions without arguments.
function BM.is(f)
	local ok, v = pcall(f)
	return ok and v and v ~= 0
end
function BM.whole(v) return math.floor(v + 0.5) end
local whole = BM.whole
function BM.send(s) try(TextPrintString, "BM@" .. s, 0.1, 0) end
local send = BM.send

-- ============================================================ messages
function UI.toast(head, body, kind) -- kind: gold, bad, phone
	local k = 0
	if kind == "gold" then k = 1 elseif kind == "bad" then k = 2 elseif kind == "phone" then k = 3 end
	send("N" .. k .. "|" .. head .. "|" .. (body or ""))
	dirty = true
end
function BM.notify(s) UI.toast(s) end

-- ============================================================ buttons
-- IsButtonPressed only reports new presses in this version of the game, so the live state is read instead
function BM.down(b)
	local ok, v = pcall(GetStickValue, b, 0)
	return ok and type(v) == "number" and v > 0.5
end
local down = BM.down
function BM.hit(b, now, rpt) -- true once per press, then repeating if rpt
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
local hit = BM.hit

-- ============================================================ numbers that are kept
function UI.online() -- is the plugin there to answer? A text without a number in it comes back as it is when it isn't
	if not UI.there then
		local ok, s = pcall(string.format, "BM?k", 0)
		UI.there = ok and type(s) == "string" and s ~= "BM?k"
	end
	return UI.there
end
function UI.get(i) -- nil: never kept
	if not UI.online() then return nil end
	local ok, s = pcall(string.format, "BM?k", i)
	if ok and s ~= "-" then return tonumber(s) end
end
function UI.put(i, v) if UI.online() then send("K " .. i .. " " .. whole(v)) end end

-- settings: UI.keep(place, key, list). Switches as 0 and 1, texts as their number in the list, numbers times 100
local KEPT, S = {}, nil
function UI.settings(s) S = s end
function UI.keep(i, key, list) table.insert(KEPT, {i = i, key = key, list = list}) end
local function code(k)
	local v = S[k.key]
	if k.list then for i, x in ipairs(k.list) do if x == v then return i - 1 end end return 0 end
	if type(v) == "number" then return whole(v * 100) end
	if v then return 1 end
	return 0
end
function UI.load()
	if UI.loaded or not UI.online() then return UI.loaded end
	for _, k in ipairs(KEPT) do
		local v = UI.get(k.i)
		if v then
			if k.list then if k.list[v + 1] ~= nil then S[k.key] = k.list[v + 1] end
			elseif type(S[k.key]) == "number" then S[k.key] = v / 100
			else S[k.key] = v == 1 end
		end
		k.was = code(k)
	end
	UI.loaded = true
	if UI.onLoad then UI.onLoad() end
	return true
end
function UI.save()
	if not UI.loaded then return end
	for _, k in ipairs(KEPT) do
		local c = code(k)
		if c ~= k.was then k.was = c UI.put(k.i, c) end
	end
end

-- ============================================================ pages
function UI.page(name, title, items, side) -- items: a list, or a function that makes it; side() = {{label, value, percent or nil}, ...}
	if type(items) == "table" then
		local t = items
		items = function() return t end
	end
	PAGES[name] = {title = title, items = items, side = side, cursor = 1}
end
-- kind: see ROOM. about() = whom the page is about (a number), and what else goes on it: {{who or 0/1, text}, ...}
function UI.screen(name, kind, about) PAGES[name].kind, PAGES[name].about = kind, about end
local main, left = nil, {} -- the menu's own tabs (the phone has others); the tab each of them was left at
function UI.tabs(list) -- {{name, page}, ...}
	main, UI.TABS = list, list
end
local function top() return stack[table.getn(stack)] end
function UI.at(name) return top() == PAGES[name] end
local function goTo(p) cursor = p.cursor or 1 dirty = true end
function UI.push(name)
	top().cursor = cursor
	table.insert(stack, PAGES[name])
	if not PAGES[name].stay then PAGES[name].cursor = 1 end
	goTo(PAGES[name])
end
local function toTab(i)
	if top() then top().cursor = cursor end
	local n = table.getn(UI.TABS)
	if i < 1 then i = n elseif i > n then i = 1 end
	tab, stack = i, {PAGES[UI.TABS[i][2]]}
	goTo(stack[1])
end
local walks
function UI.walk(on) -- true: the game gets the sticks and nothing else, so he walks while he looks at the phone. false: he stands still. nil: everything back
	if on == walks then return end
	if walks then try(PlayerLockButtonInputsExcept, false) end
	if on then
		try(PlayerSetControl, 1)
		try(PlayerLockButtonInputsExcept, true, 16, 17, 18, 19, 24)
	elseif on == false then try(PlayerSetControl, 0) end
	walks = on
end
function UI.close()
	if not UI.open then return end
	top().cursor = cursor
	UI.open, stack = false, {}
	send("MX")
	UI.save()
	UI.walk(nil)
	UI.hand = false
	try(PlayerSetControl, 1)
end
function UI.show(name, list) -- opens the menu where it was, or at a tab and a page in it: UI.show({3, "styles"}). list: other tabs
	local s = ""
	left[UI.TABS] = tab
	UI.TABS = list or main
	if UI.hand then UI.walk(nil) end
	UI.hand = list ~= nil and list.hand == true
	for i, t in ipairs(UI.TABS) do if i > 1 then s = s .. "|" end s = s .. t[1] end
	send("MT" .. s)
	if UI.colour then send("MC " .. UI.colour()) end
	UI.open = true
	-- buttons still held from opening must be released first
	held[DOWN], rep[DOWN] = GetTimer(), GetTimer() + 100000
	stack = {}
	toTab(name and name[1] or left[UI.TABS] or 1)
	if name and name[2] then UI.push(name[2]) end
	if UI.hand then UI.walk(not BM.is(PlayerIsInAnyVehicle)) else try(PlayerSetControl, 0) end
	try(SoundPlay2D, "ButtonUp")
end
local function back()
	if table.getn(stack) < 2 then UI.close() return end
	top().cursor = cursor
	table.remove(stack)
	goTo(top())
	try(SoundPlay2D, "ButtonDown")
end

UI.back = back

-- ============================================================ entries
function UI.link(label, name, d) return {label, function() UI.push(name) end, to = true, d = d} end
function UI.info(label, value) return {label, nil, value and function() return value end} end
function UI.toggle(label, key, after, d)
	local function flip() S[key] = not S[key] if after then after() end end
	return {label, flip, on = function() return S[key] end, adj = flip, d = d}
end
function UI.pick(label, key, list, pct, after) -- steps through a list of values
	local function step(way)
		local at, n = 1, table.getn(list)
		for i, v in ipairs(list) do if v == S[key] then at = i end end
		S[key] = list[math.mod(at - 1 + way + n, n) + 1]
		if after then after() end
	end
	return {label, function() step(1) end, function() if pct then return whole(S[key] * 100) .. "%" end return S[key] end, adj = step}
end

local function word(v) if v == nil or v == false then return "" end return "" .. v end
local function redraw(now)
	local page = top()
	local items = page.items()
	shown = items
	local n = table.getn(items)
	if cursor > n then cursor = n end
	if cursor < 1 then cursor = 1 end
	local kind = UI.hand and (page.kind or 2)
	local VIEW = kind and ROOM[kind] or VIEW
	local first = math.max(1, math.min(cursor - math.floor(VIEW / 2), n - VIEW + 1))
	local deep = 0
	if table.getn(stack) > 1 then deep = 1 end
	local clock, money = "", ""
	local ok, h, m = pcall(ClockGet)
	if ok and h and m then
		if m < 10 then m = "0" .. m end
		clock = h .. ":" .. m
	end
	local c = BM.num(PlayerGetMoney)
	if c then
		local d = math.floor(c / 100)
		c = math.floor(c - d * 100)
		if c < 10 then c = "0" .. c end
		money = "$" .. d .. "." .. c
	end
	local who, lines, title
	if kind and page.about then who, lines, title = page.about() end
	send("MB " .. tab - 1 .. " " .. cursor - first .. " " .. first .. " " .. n .. " " .. deep .. "|" .. (title or page.title) .. "|" .. clock .. "|" .. money)
	if kind then
		send("MH " .. kind .. " " .. UI.wall() .. " " .. (who and who + 1 or 0))
		if lines then for _, l in ipairs(lines) do send("ML " .. l[1] .. "|" .. l[2]) end end
	end
	for i = first, math.min(n, first + VIEW - 1) do
		local e, k = items[i], "-"
		if e.on then if e.on() then k = "1" else k = "0" end
		elseif kind and e.who then k = "m"
		elseif e.adj then k = "<" elseif e.to then k = ">" elseif not e[2] then k = "i" end
		local v = ""
		if e[3] then v = word(e[3]()) end
		send("MR" .. k .. e[1] .. "|" .. v)
		if kind and (e.who or e.badge or e.sub) then send("MF " .. (e.who or 0) .. " " .. (e.badge and e.badge() or 0) .. "|" .. (e.sub or "")) end
	end
	local e = items[cursor]
	if e and kind ~= HOME and kind ~= CHAT then
		local d = e.d or TEXT[e[1]]
		if type(d) == "function" then d = d() end
		if d then send("MD" .. d) end
		local side = e.side or page.side
		if side then for _, s in ipairs(side()) do send("MS " .. (s[3] and whole(s[3]) or -1) .. "|" .. s[1] .. "|" .. word(s[2])) end end
	end
	send("ME")
	dirty, drawn, kept = false, now, now
end
function UI.wall() return 0 end -- the picture behind the apps; phone.lua has the setting
function UI.dirty() dirty = true end
function UI.refresh() if UI.open then redraw(GetTimer()) end end

function UI.update(now)
	if not UI.open then return end
	if dirty then redraw(now) return end
	local n = table.getn(shown)
	local e = shown[cursor]
	local grid = UI.hand and top().kind == HOME -- three apps in a row
	if UI.hand then UI.walk(not BM.is(PlayerIsInAnyVehicle)) end
	if hit(UP, now, true) then
		if grid then cursor = math.mod(cursor + n - 4, n) + 1 else cursor = cursor - 1 if cursor < 1 then cursor = n end end
		dirty = true
	end
	if hit(DOWN, now, true) then
		if grid then cursor = math.mod(cursor + 2, n) + 1 else cursor = cursor + 1 if cursor > n then cursor = 1 end end
		dirty = true
	end
	local l, r = hit(LEFT, now, true), hit(RIGHT, now, true)
	if l or r then
		dirty = true
		if grid then if l then cursor = math.mod(cursor + n - 2, n) + 1 else cursor = math.mod(cursor, n) + 1 end
		elseif e and e.adj then if l then e.adj(-1) else e.adj(1) end
		elseif l then cursor = math.max(1, cursor - ROWS) else cursor = math.min(n, cursor + ROWS) end
	end
	-- the triggers: which of the two numbers each has depends on the port's settings
	local tl, tr = hit(10, now) or hit(11, now), hit(12, now) or hit(13, now)
	if UI.hand then tl, tr = false, false end
	if tl or tr then
		if tl then toTab(tab - 1) else toTab(tab + 1) end
		try(SoundPlay2D, "NavUp")
	elseif hit(CIRCLE, now) then
		dirty = true
		back()
	elseif hit(CROSS, now) then
		dirty = true
		if e and e[2] then e[2](1) end
	end
	if UI.open then
		if dirty or now - drawn > 1000 or now < drawn then redraw(now)
		elseif now - kept > 300 then kept = now send("MK") end
	end
end
