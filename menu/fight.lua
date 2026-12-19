-- BULLY MODERN for PS Vita - fighting styles, combos, advanced targeting and lock-on: what the buttons are, when it may run,
-- and the pages in the menu. How the moves are done: combat.lua and lock.lua, the same files as on the PC.
FIGHT = {}
local try, yes, is, down, send, notify = BM.try, BM.yes, BM.is, BM.down, BM.send, BM.notify
local STYLES = COMBAT.STYLES
local S
local SQUARE, TARGET = 6, 10
local F = {style = 1, loaded = {}}

-- moves are learned in hidden "missions": the hobo's in config/cht_move.txt, the gym teacher's in cht_wrst.txt
FIGHT.HOBO, FIGHT.GYM = {}, {"C_Wrestling_1", "C_Wrestling_2", "C_Wrestling_3", "C_Wrestling_4", "C_Wrestling_5"}
for i = 1, 17 do if i < 10 then FIGHT.HOBO[i] = "1_06_0" .. i else FIGHT.HOBO[i] = "1_06_" .. i end end
-- lessons wait for Jimmy's own moves: the first fights of the game, the hobo's and the wrestling class
local function lesson()
	if yes(MissionActiveSpecific, "1_02") then return true end
	for _, list in ipairs({FIGHT.HOBO, FIGHT.GYM}) do
		for _, m in ipairs(list) do if yes(MissionActiveSpecific, m) then return true end end
	end
	return false
end
FIGHT.lesson = lesson
function FIGHT.names() local t = {} for _, st in ipairs(STYLES) do table.insert(t, st.name) end return t end
function FIGHT.style() return STYLES[F.want or F.style] end
function FIGHT.atCloset() return F.closet end

local function loadStyle(n)
	local st = STYLES[n]
	F.style, F.ready, F.want = n, false, nil
	COMBAT.use(st)
	local groups = {}
	if st.light then
		for _, g in ipairs(st.groups or {}) do table.insert(groups, g) end
		for _, g in ipairs(COMBAT.GROUPS) do table.insert(groups, g) end
	end
	for _, g in ipairs(groups) do
		if not F.loaded[g] then
			try(LoadAnimationGroup, g)
			F.loaded[g] = true
			Wait(50) -- not all in one frame
		end
	end
	F.ready = st.light ~= nil
end
local function allowed()
	if not F.ready or is(PlayerIsInAnyVehicle) or is(MinigameIsActive) or is(MissionActive) and (not S.fightM or lesson()) then return false end
	local ok, w = pcall(PedGetWeapon, BM.me)
	return ok and w == -1
end
local function canFight()
	if not allowed() then return false end
	local me = BM.me
	return not BM.onGround(me) and not yes(PedIsPlaying, me, "/Global/HitTree", true) and not yes(PedIsPlaying, me, BM.GRAB, true)
		and (COMBAT.tree() == "BoxingPlayer" or not yes(PedIsPlaying, me, "/Global/BoxingPlayer", true)) and not yes(PedIsPlaying, me, "/Global/WrestlingACT", true)
end
-- advanced targeting. Some missions and classes take the buttons away themselves; those keep the game's own controls
local OWN_LOCK = {"1_02B", "1_09", "1_E01", "3_01D", "4_06"}
local function ownButtons()
	if is(MissionActive) then for _, m in ipairs(OWN_LOCK) do if yes(MissionActiveSpecific, m) then return true end end end
	return false
end
local function aim()
	if not (down(TARGET) or LOCK.on()) or S.lk_on and not LOCK.on() or not allowed() then return false end
	local p = BM.num(PedGetTargetPed, BM.me)
	if not p or p < 0 or p == BM.me or not yes(PedIsValid, p) or yes(PedIsDead, p) then return false end
	if yes(PedIsPlaying, BM.me, "/Global/Actions/Grapples", true) then return false end -- held or holding: the game needs the buttons
	if is(MissionActive) then -- people to talk to stay people to talk to
		if ownButtons() or not yes(PedIsInCombat, p) and not yes(PedIsInCombat, BM.me) then return false end
	end
	return true
end

-- the closet in the dorm or a hideout: its marker is the point CM_Corona of the interior that is loaded
local function closetPoint() return GetPointList(POINTLIST._CM_CORONA) end
local function atCloset()
	if AreaGetVisible() == 0 or is(MissionActive) then return false end
	local ok, x, y, z = pcall(closetPoint)
	if not ok or type(x) ~= "number" or type(y) ~= "number" then return false end
	local px, py, pz = PlayerGetPosXYZ()
	return (px - x) * (px - x) + (py - y) * (py - y) < 4 and math.abs(pz - (z or pz)) < 3
end
local function closetHint(now)
	if now < (F.lookT or 0) and F.lookT - now < 1000 then return end
	F.lookT = now + 500
	local at = atCloset()
	if at and not F.closet and not UI.open then notify("Hold D-pad Down to change fighting style") end
	F.closet = at
end

-- ============================================================ on the screen: hits in a row, whom he is locked on to, what the buttons do
local RANKS = {{3, "Nice"}, {5, "Great"}, {8, "Brutal"}, {12, "Savage"}, {16, "Unstoppable"}}
local function draw(now)
	if now < (F.drawT or 0) and F.drawT - now < 1000 then return end
	F.drawT = now + 120
	local c, ms = COMBAT.combo()
	local left = 0
	if c then left = math.max(0, 100 - math.floor((now - c.t) * 100 / ms))
	elseif F.last and now - F.last.t < 900 and now >= F.last.t then c = F.last end
	if c and S.hits and c.n > 1 then
		local word = ""
		for _, k in ipairs(RANKS) do if c.n >= k[1] then word = k[2] end end
		if c.label and c.labelT and now - c.labelT < 900 then word = c.label end
		send("C " .. c.n .. " " .. math.floor(c.dmg) .. " " .. left .. "|" .. word)
	end
	local m, hp, n, foe = LOCK.info()
	if not m and S.levels ~= "Off" and down(TARGET) then -- the game's own targeting shows it as well
		local p = BM.num(PedGetTargetPed, BM.me)
		if p and p >= 0 and p ~= BM.me and LEVELS.of(p) and not yes(PedIsDead, p) then
			local d = FOE.distance(p)
			if d < 100 then send("Z " .. math.floor(d + 0.5) .. " " .. math.max(0, math.min(100, math.floor((BM.num(PedGetHealth, p) or 0) * 100 / math.max(1, BM.num(PedGetMaxHealth, p) or 100)))) .. " 0|" .. LEVELS.name(p)) end
		end
	end
	if m then send("Z " .. m .. " " .. hp .. " " .. n .. (LEVELS.of(foe) and "|" .. LEVELS.name(foe) or "")) end
	local power = COMBAT.power()
	if m and S.bars and m < 8 and COMBAT.aiming() and S.advanced and not CLUB.foes() then
		local max = BM.num(PedGetMaxHealth, BM.me) or 100
		send("F" .. math.max(0, math.min(100, math.floor((PlayerGetHealth() or 0) * 100 / math.max(1, max)))) .. "|" .. FIGHT.me() .. "|" .. hp .. "|" .. LEVELS.name(foe))
	end
	local kept = LOCK.kept()
	if kept and not F.kept then F.keptT = now end
	F.kept = kept
	if COMBAT.aiming() then
		F.aimT = F.aimT or now
		if not F.hintT then F.hintT = now end
		if HUD.skills() then -- the modern HUD shows the moves by itself
		elseif S.advanced and down(12) or S.advanced and down(13) then send("IGUARD   SUBSTITUTIONS " .. COMBAT.marks() .. "|+ Square throw   + Triangle super   + Circle power move   + X breaker   + Up charge")
		elseif COMBAT.wounded() then send("IFINISH IT!|Hold R and press Triangle")
		elseif S.hints or now - F.hintT < 3500 and now >= F.hintT then
			if S.advanced then send("IFIGHTER CONTROLS|Square light   Triangle heavy   Circle special   X jump   R guard   Stick twice: dash   D-pad left / right: off")
			else send("IVANILLA CONTROLS|D-pad left / right: fighter controls") end
		end
	else
		if F.aimT and now - F.aimT > 20000 then F.hintT = nil end
		F.aimT = nil
		if kept and now >= F.keptT and now - F.keptT < 2000 then send("ILOCKED ON|Tap L to let go   Right stick or its click: next opponent") end
	end
	if F.shout and now < F.shoutT and F.shoutT - now < 3000 then send("Y" .. F.shout) else F.shout = nil end
end
function FIGHT.me() -- Jimmy's name over his health, with the power meter behind it
	if not S.advanced or not FIGHT.style().light then return "JIMMY" end
	if COMBAT.rage() then return "JIMMY  RAGE" end
	local p = math.floor(COMBAT.power())
	if p >= 300 then return "JIMMY  POWER MAX" end
	return "JIMMY  POWER " .. math.floor(p / 100) .. "." .. math.floor(math.mod(p, 100) / 10)
end
local function shout(big, small, ms) F.shout, F.shoutT = big .. "|" .. (small or ""), GetTimer() + (ms or 900) end
FIGHT.shout = shout
-- the one he was fighting is down
local function watch(now)
	local p = LOCK.target()
	local hp = PlayerGetHealth() or 0
	if F.foe and p ~= F.foe then
		local old, t = F.foe, F.foeT
		F.foe = nil
		if S.advanced and S.bars and now - t < 400 and not CLUB.foes() and not TRAIN.on() and yes(PedIsValid, old) and (yes(PedIsDead, old) or (BM.num(PedGetHealth, old) or 1) <= 0) then
			if hp >= F.foeHp then shout("K.O.", "PERFECT", 1400) else shout("K.O.", nil, 1200) end
		end
	end
	if p then
		if F.foe ~= p then F.foe, F.foeHp = p, hp end
		F.foeT = now
	end
end
-- ============================================================ the camera of a fighting game: from the side, both of them in the picture
FIGHT.CAMERAS = {"Off", "Fight club", "Always"}
local function cameraOff()
	if not F.cam then return end
	F.cam = nil
	try(CameraReturnToPlayer)
end
local function camera(now)
	local p = LOCK.target()
	local want = p and not FPV.on() and S.camera ~= "Off" and S.advanced and (S.camera == "Always" or CLUB.foes()) and not is(MissionActive) and COMBAT.aiming() and yes(PedIsValid, p)
	local ok, px, py, pz
	if want then ok, px, py, pz = pcall(PedGetPosXYZ, p) end
	if not want or not ok or not px or type(CameraSetXYZ) ~= "function" then
		if F.cam and now - F.cam.seen > 350 then cameraOff() end
		return
	end
	local x, y, z = PlayerGetPosXYZ()
	local dx, dy = px - x, py - y
	local d = math.sqrt(dx * dx + dy * dy)
	if d > 7 then if F.cam and now - F.cam.seen > 350 then cameraOff() end return end
	local c = F.cam
	if d > 0.3 then dx, dy = dx / d, dy / d elseif c then dx, dy = c.dx, c.dy else return end
	local mx, my, mz = (x + px) / 2, (y + py) / 2, (z + pz) / 2
	local far = math.max(3.8, 2.6 + d)
	local nx, ny = -dy, dx -- of the two sides the one the camera is on already
	if c and (c.x - mx) * nx + (c.y - my) * ny < 0 then nx, ny = dy, -dx end
	local tx, ty, tz = mx + nx * far, my + ny * far, mz + 1.4
	if not c then c = {x = tx, y = ty, z = tz, mx = mx, my = my, mz = mz, t = now} F.cam = c end
	local k = math.min(1, math.max(0, now - c.t) * 0.007)
	c.x, c.y, c.z = c.x + (tx - c.x) * k, c.y + (ty - c.y) * k, c.z + (tz - c.z) * k
	c.mx, c.my, c.mz = c.mx + (mx - c.mx) * k, c.my + (my - c.my) * k, c.mz + (mz - c.mz) * k
	c.t, c.seen, c.dx, c.dy = now, now, dx, dy
	local right = dx * (c.my - c.y) - dy * (c.mx - c.x) -- is the opponent on the right of the picture?
	if right >= 0 then c.side = 1 else c.side = -1 end
	try(CameraSetXYZ, c.x, c.y, c.z, c.mx, c.my, c.mz + 0.9)
end

function FIGHT.start(s)
	S = s
	LOCK.start({S = S, me = function() return BM.me end, mine = function(p) return STREET.mine(p) end,
		hold = function() return down(TARGET) end, attack = function() return down(SQUARE) end, click = function() return down(15) end,
		bare = function() local ok, w = pcall(PedGetWeapon, BM.me) return ok and w == -1 end,
		can = function()
			if is(PlayerIsInAnyVehicle) or is(MinigameIsActive) or lesson() or ownButtons() then return false end
			return not yes(PedIsPlaying, BM.me, "/Global/Actions/Grapples", true)
		end})
	COMBAT.start({me = function() return BM.me end, can = canFight, onGround = function(p) return BM.onGround(p) end, normal = function() BM.normal() end,
		notify = notify, attack = function() return down(SQUARE) end, missions = function() return is(MissionActive) end,
		aside = function(way) return LOCK.flick(way == "rl" and 1 or -1, true) end, aim = aim,
		advanced = function() return S.advanced end, named = function() return S.advanced end,
		switch = function()
			S.advanced = not S.advanced
			F.hintT = GetTimer()
			try(SoundPlay2D, "ButtonUp")
		end,
		button = down, guard = function() return down(12) or down(13) end, shout = shout, side = function() return F.cam and F.cam.side end,
		lock = function(on) -- everything but Square, Triangle, Circle, Cross, R, D-pad left/right and the right stick
			if on then try(PlayerLockButtonInputsExcept, true, 2, 3, 4, 5, 10, 11, 14, 15, 16, 17, 24) else try(PlayerLockButtonInputsExcept, false) end
		end,
		threat = function(now) return S.st_guard == "Off" and S.st_dodge and STREET.threat(now) end,
		flow = function() return S.flow or TRAIN.on() end,
		dash = function() if S.lk_dash and LOCK.target() then return 7 end end,
		auto = function()
			if TRAIN.on() and not TRAIN.free() then return "Off" end -- there he has to do it himself
			return S.auto
		end,
		pick = function() return S.combo end,
		partner = function() return TRAIN.partner() end, landed = function(id) TRAIN.landed(id) end,
		comboEnd = function(n, dmg)
			F.last = {n = n, dmg = dmg, t = GetTimer()}
			TRAIN.ended()
			if n < 4 or TRAIN.on() then return end
			local old = LIFE.stat("combo")
			LIFE.earn(math.min(n, 30) * 2)
			if LIFE.best("combo", n) and old > 0 then UI.toast("NEW BEST COMBO", n .. " hits, " .. math.floor(dmg) .. " damage", "gold") end
		end})
end
function FIGHT.release() cameraOff() COMBAT.release() LOCK.release() end
function FIGHT.parried(now, p) COMBAT.parried(now) LOCK.to(p) shout("PARRY", nil, 450) try(SoundPlay2D, "NavUp") end
local function flickAside() -- the right stick, while advanced targeting doesn't need it
	if not LOCK.target() or COMBAT.advanced() then F.centre = nil return end
	local ok, x = pcall(GetStickValue, 18, 0)
	if not ok or type(x) ~= "number" then return end
	if math.abs(x) < 0.35 then F.centre = true
	elseif math.abs(x) > 0.7 and F.centre then
		F.centre = nil
		if x > 0 then LOCK.flick(1) else LOCK.flick(-1) end
	end
end
function FIGHT.update(now, off)
	-- at the start, and after a pause (loading, a cutscene) in which the game may have dropped the animations
	if not F.seen or now - F.seen > 3000 and not off or now < F.seen then F.loaded, F.want = {}, F.want or F.style end
	F.seen = now
	closetHint(now)
	if F.want and not BM.hasJob() then
		local n = F.want
		BM.job(function() loadStyle(n) end)
		return
	end
	LOCK.update(now, off)
	if off then cameraOff() else flickAside() watch(now) camera(now) end
	COMBAT.update(now, off)
	if not off then draw(now) end
end
function FIGHT.choose(i)
	F.want, S.style = i, i
	if not S.combo then S.combo = "Best" end
	local there
	for _, n in ipairs(COMBAT.picks(STYLES[i])) do if n == S.combo then there = true end end
	if not there then S.combo = "Best" end
end

-- ============================================================ pages
local function noStyle(items) table.insert(items, {"Jimmy's own moves have no combos", nil}) table.insert(items, UI.link("Choose a fighting style", "styles")) end
UI.page("combo", "COMBO", function() -- one combo: every hit, and Jimmy can show it
	local st, t = FIGHT.style(), F.look
	local _, _, does, more = COMBAT.explain(st, t)
	if more then does = does .. " " .. more end
	local items = {{"Show me", function()
		if not S.flow then notify("Turn the combo system on first") return end
		local ids = {}
		for i = 2, table.getn(t) do table.insert(ids, t[i]) end
		UI.close()
		COMBAT.play(ids)
	end, d = does .. " Stand in front of somebody and Jimmy does it for you."},
		{"Make it my one-button combo", function() S.combo = t[1] if S.auto ~= "One press" then S.auto = "One press" end notify("Square now does: " .. t[1]) end, d = "From now on one press of Square does this whole combo."},
		{"Practice it", function() TRAIN.start(F.lookAt) end, d = "In the warehouse, with somebody who can take it."}}
	for i = 2, table.getn(t) do
		local how, name = COMBAT.how(st, t[i])
		table.insert(items, {i - 1 .. ". " .. name, nil, function() return how end, d = does})
	end
	return items
end)
UI.page("guide", "COMBO LIST", function()
	local st, items = FIGHT.style(), {}
	for i, c in ipairs(COMBAT.list(st)) do
		local t, at = c, i
		table.insert(items, {t[1], function() F.look, F.lookAt = t, at UI.push("combo") end, function() if TRAIN.done(at) then return "learned" end end, to = true,
			d = function() local line, _, does, more = COMBAT.explain(st, t) return line .. ".  " .. does .. " " .. (more or "") end})
	end
	if not items[1] then noStyle(items) return items end
	table.insert(items, {"Counter", nil, function() return "X, then Square" end, d = "Dodge a blow with X, then hit at once: it stuns them."})
	table.insert(items, {"Against grabs", nil, function() return "X" end, d = "X dodges a grab, or breaks free right after. Prefects, police and other adults are thrown to the ground."})
	return items
end)
UI.page("styles", "FIGHTING STYLE", function()
	local items = {}
	for i, st in ipairs(STYLES) do
		local n, name = i, st.name
		table.insert(items, {name, function() FIGHT.choose(n) notify("Style: " .. name) end, function() if (F.want or F.style) == n then return "ON" end end,
			d = st.light and "Every punch, kick and special of this fighter. None of Jimmy's own moves are mixed in." or "The moves of the game, with everything he has learned."})
	end
	return items
end)
local function row(name, how, d) return {name, nil, function() return how end, d = d} end
UI.page("controls", "FIGHTER CONTROLS", {
	row("Light attack", "Square", "Three in a row make the basic combo. Lock on first: tap L, or just hit somebody who is after you."),
	row("Heavy attack", "Triangle", "After light hits it launches, finishes or stuns."),
	row("Specials", "Circle", "With the stick forward, back or sideways it is another one. The style decides which."),
	row("Side, back, forward", "Stick + Square", "At the start of a combo: side hook, sweep, or a lunge from farther away. Tekken fighters start their own strings like this."),
	row("Kicks and uppercut", "Stick + Triangle", "Forward and sideways are kicks, for Tekken fighters the start of a string; back is an uppercut. For Kazuya back is the unblockable: slow, but no guard stops it."),
	row("Out of a dash", "Forward x2, button", "A running punch or knee. Tekken fighters: Square Wind God Fist (at once: electric), Circle their low, Triangle the 10-hit combo."),
	row("10-hit combo", "Dash, Triangle", "Tekken fighters. Then one press of any button for each of the other nine blows."),
	row("Captain Falcon", "Square, Triangle", "While they are in the air: Square is an up air, up to four, Triangle the knee. Press it right after a hit, or it is a weak one. In a jump Triangle is the stomp; stick forward the knee, back the back air."),
	row("Rock Lee", "Square x4, stick", "The fifth blow with the stick: up is a launcher, down breaks a guard, sideways the nunchaku rush."),
	row("Somebody else", "Stick at him", "Attack with the stick towards a second enemy: hits him, and the lock stays."),
	row("Rage", "R + Triangle", "With a quarter of his health left Jimmy hits harder, and one super is free."),
	row("Guard", "hold R", "Blows hardly hurt, and Jimmy stays on his feet. Grabs go through a guard: step away from those."),
	row("Parry", "R just in time", "Guard right before the blow lands: they stumble, power goes up, and your next hit is a counter."),
	row("Throw", "R + Square", "Goes through a guard and puts them on the floor."),
	row("Power move", "R + Circle", "One bar: the special of that direction, much harder, and nothing stops it."),
	row("Super", "R + Triangle", "Three bars: a whole combo. Only one bar when they have a fifth of their health left."),
	row("Breaker", "R + X", "One bar, while somebody is hitting you: throws him off."),
	row("Substitution", "R just too late", "Right after a blow lands Jimmy changes places with them and stands behind them, unhurt. Four times; one comes back every seven seconds. Not in missions."),
	row("Charge power", "R + D-pad Up", "Hold both: the meter fills, but there is no guard."),
	row("Team-up", "R + D-pad Down", "With whoever you go steady with next to you: both of you at once. Every 25 seconds."),
	row("Three ways to end", "Stick + third Square", "Forward sends them flying, back launches them, sideways stuns them."),
	row("Dash in", "Forward twice", "Runs up to them, also from farther away."),
	row("Dodge back", "Back twice", "Nothing hits Jimmy at the start of it."),
	row("Sidestep", "Left or right twice", "Round them, out of the way of a straight blow."),
	row("Jump", "X", "Square or Triangle in the air attack. X just as a blow comes dodges it."),
	row("Next opponent", "Right stick", "Flick it to that side, or click it for the next one round."),
})
local function stepStyle(way)
	local n = table.getn(STYLES)
	FIGHT.choose(math.mod((F.want or F.style) - 1 + way + n, n) + 1)
end
function FIGHT.pages()
	local function pickCombo(way)
		local list, at = COMBAT.picks(FIGHT.style()), 1
		local n = table.getn(list)
		if n == 0 then notify("Choose a fighting style first") return end
		for i, v in ipairs(list) do if v == S.combo then at = i end end
		S.combo = list[math.mod(at - 1 + way + n, n) + 1]
	end
	UI.page("fight", "FIGHT", {
		{"Fighting style", function() UI.push("styles") end, function() return FIGHT.style().name end, adj = stepStyle},
		UI.pick("One-button combo", "auto", COMBAT.AUTOS),
		{"Which combo", function() pickCombo(1) end, function() return S.combo end, adj = pickCombo},
		UI.link("Combo list", "guide"),
		{"Combo practice", function() TRAIN.start(0) end, to = true},
		{"Mokujin practice", TRAIN.mokujin, to = true, d = "An opponent who fights back, with the moves of another fighter every round."},
		UI.link("Make your own style", "maker"), UI.link("Make your own combo", "mycombo"),
		UI.toggle("Fighter controls", "advanced"), UI.link("Fighter controls: the list", "controls"), UI.pick("Fight camera", "camera", FIGHT.CAMERAS), UI.toggle("Health and power bars", "bars"), UI.pick("Smarter enemies", "foes", {"Off", "Normal", "Hard"}), UI.pick("Enemy levels", "levels", {"Off", "Normal", "Hard"}), UI.toggle("Knockback", "knock"), UI.toggle("Stuns", "stun"),
		UI.toggle("Lock-on", "lk_on"), UI.pick("Lock-on button", "lk_mode", LOCK.MODES), UI.pick("Lock on by itself", "lk_auto", LOCK.AUTO), UI.toggle("Dash attacks", "lk_dash"), UI.toggle("Combo system", "flow"),
		UI.toggle("Reverse grabs of adults", "st_reverse"), UI.toggle("X to dodge", "st_dodge"), UI.pick("Auto defence", "st_guard", STREET.GUARDS),
		UI.toggle("Styles in missions too", "fightM"), UI.toggle("Hit counter", "hits"), UI.toggle("Always show the buttons", "hints"),
	}, function()
		local n, all = TRAIN.count()
		return {{"Style", FIGHT.style().name}, {"Combos learned", n .. " of " .. all, all > 0 and n * 100 / all or nil}, {"Best combo", LIFE.stat("combo") .. " hits"},
			{"Knock-outs", LIFE.stat("ko")}, {"Fight club", CLUB.title()}}
	end)
end
