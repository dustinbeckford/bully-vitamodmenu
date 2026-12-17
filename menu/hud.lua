-- BULLY MODERN for PS Vita - the modern HUD: health and power as slim bars, stars for trouble, money, and the strong moves with what they
-- need. The plugin draws it (overlay/hud.h). An older plugin knows nothing of it: then, and in missions, everything stays as the game has it.
HUD = {STYLES = {"Modern", "Classic"}}
local TROUBLE, HEALTH = 0, 4 -- the game's own meters, by their place in its HUD
local H = {}
function HUD.there() -- does the plugin know the modern HUD?
	if H.there == nil and UI.online() then
		local ok, s = pcall(string.format, "BM?h", 0)
		H.there = ok and s == "2"
	end
	return H.there
end
local function meters(now, hide)
	if not hide then
		if H.was then for id, v in pairs(H.was) do if v then BM.try(ToggleHUDComponentVisibility, id, true) end end H.was = nil end
		return
	end
	if H.hideT and now < H.hideT and H.hideT - now < 2000 then return end
	H.hideT = now + 1000 -- the game shows them again now and then
	if not H.was then H.was = {[TROUBLE] = true, [HEALTH] = true} end
	for id in pairs(H.was) do BM.try(ToggleHUDComponentVisibility, id, false) end
end
local function bit(v) if v then return 1 end return 0 end
function HUD.skills() return H.skills end
function HUD.update(now, off)
	local S = BM.S
	local on = S.hud == "Modern" and not BM.is(MissionActive) and not BM.is(MinigameIsActive) and HUD.there()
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
	BM.send("W " .. hp .. " " .. power .. " " .. stars .. " " .. bit(S.st_speedo == "mph") .. "|$" .. d .. "." .. c)
	if H.skills then
		local rage, free = COMBAT.rage()
		BM.send("J 1 " .. bit(power >= 300 or rage and free or COMBAT.wounded()) .. " " .. bit(power >= 100) .. " " .. bit(power >= 100) .. " " .. COMBAT.marks())
	end
end
