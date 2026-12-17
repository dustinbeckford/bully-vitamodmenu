-- BULLY MODERN - lock-on: Jimmy stays on one opponent, also when he runs off (up to 25 metres). Hold the targeting button for as
-- long as it should last, or tap it once to lock on and once more to let go (S.lk_mode, see LOCK.MODES).
-- A flick of the right stick goes to the next one on that side, a click of it to the next one round; when somebody goes down the
-- lock moves on by itself. The same file runs on the PC and on the PS Vita.
-- LOCK.start(env): S me() can() hold() click() mine(p) bare() = no weapon in his hands; S.lk_on S.lk_mode = the settings
LOCK = {RANGE = 25, MODES = {"Tap or hold", "Hold", "Press"}}
local E
local L = {t = 0}
local TAP_MS, BACK_MS, FIND_MS, NEAR = 250, 5000, 600, 10
local LOSE_MS, REACH = 1500, 15 -- how long somebody may be out of range; how far away people who don't fight can be chosen

local function try(f, ...)
	if type(f) ~= "function" then return false end
	return pcall(f, unpack(arg))
end
local function yes(f, ...)
	local ok, v = try(f, unpack(arg))
	return ok and v and v ~= 0
end
local function num(f, ...)
	local ok, v = try(f, unpack(arg))
	if ok and type(v) == "number" then return v end
end
local function up(p) return p and p >= 0 and yes(PedIsValid, p) and not yes(PedIsDead, p) and (num(PedGetHealth, p) or 1) > 0 end
local function way(p) -- distance, and the direction he is in
	local ok, px, py = try(PedGetPosXYZ, p)
	if not ok or not px then return 1000, 0 end
	local x, y = PlayerGetPosXYZ()
	return math.sqrt((px - x) * (px - x) + (py - y) * (py - y)), math.atan2(py - y, px - x)
end
local function turn(a) -- an angle between -pi and pi; more than 0 = to the left
	while a > math.pi do a = a - 2 * math.pi end
	while a < -math.pi do a = a + 2 * math.pi end
	return a
end
local function after(p) return num(PedGetTargetPed, p) == E.me() and yes(PedIsInCombat, p) end
local function people(r)
	local x, y, z = PlayerGetPosXYZ()
	local t = {PedFindInAreaXYZ(x, y, z, r)}
	table.remove(t, 1)
	local foes, others = {}, {}
	for _, p in ipairs(t) do
		if p ~= E.me() and up(p) and not E.mine(p) and not yes(PedIsInAnyVehicle, p) then
			local d, a = way(p)
			local e = {p = p, d = d, a = a}
			if after(p) then table.insert(foes, e) elseif d < REACH then table.insert(others, e) end
		end
	end
	return foes, others
end
local function set(p)
	L.p, L.out = p, nil
	try(PedLockTarget, E.me(), p, 3)
end
local function release()
	if L.p then try(PedLockTarget, E.me(), -1) end
	L.p, L.n = nil, nil
end
-- the one that is closest to straight ahead and not too far away
local function best(list, a)
	local b, at
	for _, e in ipairs(list) do
		local s = e.d + math.abs(turn(e.a - a)) * 5
		if not at or s < at then b, at = e.p, s end
	end
	return b
end
-- side: 1 = left, -1 = right, 0 = the next one round (to the right)
local function switch(side)
	local foes, others = people(LOCK.RANGE)
	if not foes[1] or not foes[2] and foes[1].p == L.p then for _, e in ipairs(others) do table.insert(foes, e) end end
	local _, a = way(L.p)
	local b, at, far, farAt
	for _, e in ipairs(foes) do
		if e.p ~= L.p then
			local d = turn(e.a - a)
			if side <= 0 then d = -d end
			if d < 0 then -- on the other side: only when nobody is on this one, and then the farthest round
				if not farAt or d < farAt then far, farAt = e.p, d end
			elseif not at or d < at then b, at = e.p, d end
		end
	end
	if not b and side == 0 then b = far end
	if not b then return false end
	set(b)
	L.flash = L.now
	try(SoundPlay2D, "NavUp")
	return true
end
function LOCK.target() return L.p end
function LOCK.kept() return L.stay ~= nil and L.p ~= nil end -- without the button
-- the fighting buttons: with the button held always, without it only near the opponent, so that Jimmy can run and get in cars
function LOCK.on()
	if E.hold() and L.stay ~= false then return true end
	return L.stay and L.p ~= nil and way(L.p) < NEAR or false
end
-- is he to be locked on? L.stay = since when he is locked on without the button; false = pressed to let go, and not up yet
local function wanted(now, off)
	local S = E.S
	if not S.lk_on then L.stay, L.raw = nil, nil return false end
	local raw = E.hold()
	if off then L.raw = raw return false end -- a press in a menu is none here
	local pressed, let = raw and not L.raw, L.raw and not raw
	L.raw = raw
	if S.lk_mode == "Hold" then L.stay = nil return raw end
	if pressed then
		L.down, L.had, L.t = now, L.stay, 0
		if S.lk_mode == "Press" then
			if L.had then L.stay = false else L.stay = now end
		end
	elseif let then
		if L.stay == false or S.lk_mode ~= "Press" and L.had then L.stay = nil
		elseif S.lk_mode ~= "Press" and L.down and now - L.down < TAP_MS then
			L.stay = now
			if L.p then set(L.p) end -- from now on the script holds him, not the button
		end
		L.had, L.down = nil, nil
	end
	if L.stay and not raw and not E.bare() then L.stay = nil end -- aiming a weapon needs the button
	if L.stay == false then return false end
	return raw or L.stay ~= nil
end
-- a flick of the right stick; near an opponent it stays a special move of advanced targeting (then this says no)
function LOCK.flick(side, near)
	if not L.p then return false end
	if near and way(L.p) < 3.2 then return false end
	return switch(side)
end
function LOCK.info() -- distance, condition (0 to 100), how many are after Jimmy
	if not L.p then return nil end
	local hp, max = num(PedGetHealth, L.p) or 0, num(PedGetMaxHealth, L.p) or 100
	return math.floor(way(L.p) + 0.5), math.max(0, math.min(100, math.floor(hp * 100 / math.max(1, max)))), L.n or 0, L.p
end
function LOCK.release() if E then release() end L.stay, L.back, L.raw, L.had, L.down = nil, nil, nil, nil, nil end
function LOCK.start(env) E = env end
function LOCK.update(now, off)
	if not E then return end
	if now < L.t - 1000 then L = {t = 0} end
	L.now = now
	local want = wanted(now, off)
	if not want or not E.can() then
		if L.p then
			if want or off then L.back, L.backT = L.p, now end -- held by somebody, or a menu: afterwards back to him
			release()
		end
		if not want and not off then L.back = nil end
		if L.stay and L.backT and now - L.backT > BACK_MS then L.stay, L.back = nil, nil end
		return
	end
	local click = E.click()
	local clicked = click and not L.click
	L.click = click
	if clicked and L.p then switch(0) end
	if now < L.t then return end
	L.t = now + 120
	local foes = people(LOCK.RANGE)
	L.n = table.getn(foes)
	if not L.p then
		if L.back then
			local p = L.back
			L.back, L.backT = nil, nil
			if up(p) and way(p) < LOCK.RANGE then set(p) return end
		end
		local p = num(PedGetTargetPed, E.me())
		if p and p ~= E.me() and up(p) and not E.mine(p) then -- whom the game has chosen: from now on he is kept
			if L.stay then set(p) else L.p = p end
		else
			local h = num(PedGetHeading, E.me()) or 0
			p = best(foes, h + math.pi / 2)
			if not p and L.stay then -- a press means somebody, also when nobody is fighting yet
				local _, others = people(REACH / 2)
				p = best(others, h + math.pi / 2)
			end
			if p then set(p) elseif L.stay and now - L.stay > FIND_MS then L.stay = nil end
		end
		return
	end
	if not up(L.p) then -- down: on to the next one
		local _, a = way(L.p)
		local p = best(foes, a)
		if p then set(p) else release() L.stay = nil end
		return
	end
	if way(L.p) > LOCK.RANGE or yes(PedIsInAnyVehicle, L.p) then
		L.out = L.out or now
		if now - L.out > LOSE_MS then release() L.stay = nil return end
	else L.out = nil end
	if num(PedGetTargetPed, E.me()) ~= L.p then try(PedLockTarget, E.me(), L.p, 3) end -- the game lets go of people who are far away
end
