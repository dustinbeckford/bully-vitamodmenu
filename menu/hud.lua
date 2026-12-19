-- BULLY MODERN for PS Vita - the modern HUD: health and power as slim bars, stars for trouble, money, and the strong moves with what they
-- need. The plugin draws it (overlay/hud.h). An older plugin knows nothing of it: then, and in missions, everything stays as the game has it.
HUD = {STYLES = {"Modern", "Classic"}}
-- the game's own parts, by their place in its HUD: trouble, health, time of day, radar, money, the clock that comes up when Jimmy should
-- be in class (15), weapon. Never the social prompts (23 to 36, and 37): the game only lets Jimmy greet, apologize and so on while those
-- are visible. They sit where the strong moves are drawn, so those move up while one shows
local GAME = {0, 4, 6, 11, 13, 15, 20}
local function prompts() -- is one of the social prompts on the screen?
	for id = 23, 36 do local ok, v = pcall(HUDComponentGetVisibility, id) if ok and v then return true end end
	return false
end
local H = {}
-- HUD part test (Settings): hides one more part of the game's HUD, by its number, to find which one a piece on the screen is
HUD.TEST = {"Off"}
for i = 0, 47 do table.insert(HUD.TEST, "" .. i) end
-- The two clocks (6 and 15) only listen to what a script shows or hides while they are locked; otherwise the game shows them whenever it
-- likes. All other parts are unlocked. H.locked = how it was before, where that had to change
-- The game takes that lock away again whenever a save is loaded and after every knockout, so it is looked at every frame.
local CLOCK = {[6] = true, [15] = true}
local function prepare(id)
	local ok, v = pcall(HUDComponentGetLocked, id)
	v = ok and v and v ~= 0 or false
	local want = CLOCK[id] or false
	if v ~= want then BM.try(ToggleHUDComponentLocked, id, want) H.locked[id] = v end
end
local function asBefore(id) if H.locked[id] ~= nil then BM.try(ToggleHUDComponentLocked, id, H.locked[id]) H.locked[id] = nil end end
local function test(hide)
	local id = hide and tonumber(BM.S.hudtest or "") or nil
	if H.test and H.test ~= id then -- the one tried before comes back, if it was there: some parts are only shown at times (a newspaper, the fade to black)
		if H.testWas then BM.try(ToggleHUDComponentVisibility, H.test, true) end
		if not (H.was and H.was[H.test] ~= nil) then asBefore(H.test) end
		H.test = nil
	end
	if id then
		if H.test ~= id then
			local ok, v = pcall(HUDComponentGetVisibility, id)
			H.test, H.testWas = id, ok and v and v ~= 0
			prepare(id)
		end
		BM.try(ToggleHUDComponentVisibility, id, false)
	end
end
function HUD.there() -- does the plugin know the modern HUD?
	if H.there == nil and UI.online() then
		local ok, s = pcall(string.format, "BM?h", 0)
		H.there = ok and s == "2"
	end
	return H.there
end
local function meters(now, hide)
	H.locked = H.locked or {}
	test(hide)
	if not hide then
		if H.was then for id, v in pairs(H.was) do if v then BM.try(ToggleHUDComponentVisibility, id, true) end end H.was = nil end
		for id, v in pairs(H.locked) do BM.try(ToggleHUDComponentLocked, id, v) end
		H.locked = {}
		return
	end
	if not H.was then -- what the game showed, to give it back as it was
		H.was = {}
		for _, id in ipairs(GAME) do local ok, v = pcall(HUDComponentGetVisibility, id) H.was[id] = not ok or v ~= false prepare(id) end
	end
	for id in pairs(CLOCK) do prepare(id) end
	for _, id in ipairs(GAME) do BM.try(ToggleHUDComponentVisibility, id, false) end -- every frame: the game shows them again now and then
end
local function bit(v) if v then return 1 end return 0 end
function HUD.skills() return H.skills end
function HUD.modern() return H.on end
function HUD.update(now, off)
	local S = BM.S
	local on = S.hud == "Modern" and not BM.is(MissionActive) and not BM.is(MinigameIsActive) and HUD.there()
	H.on = on
	if not on or not off then meters(now, on) end
	H.skills = false
	if not on or off then return end
	H.skills = COMBAT.advanced() and COMBAT.aiming()
	if H.t and now < H.t and H.t - now < 1000 then return end
	H.t = now + 100
	local max = BM.num(PedGetMaxHealth, BM.me) or 100
	local hp = math.max(0, math.min(100, math.floor((PlayerGetHealth() or 0) * 100 / math.max(1, max))))
	local power = math.floor(COMBAT.power())
	local stars = math.min(5, math.ceil((BM.num(PlayerGetPunishmentPoints) or 0) / 60))
	local cents = math.floor(BM.num(PlayerGetMoney) or 0)
	local d = math.floor(cents / 100)
	local c = cents - d * 100
	if c < 10 then c = "0" .. c end
	local clock, w = "", BM.num(PedGetWeapon, BM.me) or -1
	local ok, hh, mm = pcall(ClockGet)
	if ok and hh and mm then
		local half = "AM"
		if hh >= 12 then half = "PM" end
		hh = math.mod(hh, 12)
		if hh == 0 then hh = 12 end
		if mm < 10 then mm = "0" .. mm end
		clock = hh .. ":" .. mm .. " " .. half
	end
	local name, n = "", ""
	if w ~= -1 then
		name = WHEEL.NAMES[w] or "Weapon"
		local k = BM.num(PedGetAmmoCount, BM.me, w)
		if k and k > 1 then n = "" .. math.floor(k) end
	end
	BM.send("W " .. hp .. " " .. power .. " " .. stars .. " " .. bit(S.st_speedo == "mph") .. "|$" .. d .. "." .. c .. "|" .. clock .. "|" .. name .. "|" .. n)
	if H.skills then
		local throw, super, more, breaker = COMBAT.ready()
		BM.send("J " .. bit(throw) .. " " .. bit(super) .. " " .. bit(more) .. " " .. bit(breaker) .. " " .. COMBAT.marks() .. " " .. bit(prompts()))
	end
end
