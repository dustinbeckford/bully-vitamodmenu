-- BULLY MODERN for PS Vita - the weapon wheel, as in GTA. Hold D-pad Left: the wheel; the right stick picks a slot, Circle, L or R go
-- through what is in it. Cross, letting go of the right stick over a slot, or letting go of D-pad Left takes it. A quick tap goes back to
-- the weapon before. Not while locked on (D-pad Left belongs to the fight then).
-- The game lets Jimmy carry one bat, plank and so on at a time and drops it for any other weapon; the wheel keeps every one he has had
-- and hands it back when it is chosen. Weapons with ammo the game keeps itself; used up, they leave the wheel.
WHEEL = {}
local GROUPS = {{"Unarmed", {-1}}, {"Slingshots", {303, 306}}, {"Spud guns", {305, 396}}, {"Rockets", {307}},
	{"Throw", {301, 349, 309, 312, 313, 358, 320, 325}}, {"Pranks", {394, 399, 346, 372}},
	{"Melee", {300, 357, 299, 323, 324, 342, 404, 409, 410}}, {"Tools", {328, 321, 326, 437}}}
local AMMO = {[2] = true, [3] = true, [4] = true, [5] = true, [6] = true} -- groups whose weapons are counted
WHEEL.NAMES = {[-1] = "Fists", [303] = "Slingshot", [306] = "Super Sling", [305] = "Spud Gun", [396] = "Super Spud", [307] = "Rockets",
	[301] = "Firecracker", [349] = "Marbles", [309] = "Stink Bomb", [394] = "Itch Powder", [312] = "Eggs", [313] = "Snowballs",
	[326] = "Extinguisher", [321] = "Spray Can", [328] = "Camera", [320] = "Newspapers", [399] = "Bag of Poo", [300] = "Baseball Bat",
	[357] = "Cricket Bat", [299] = "Yardstick", [323] = "Two-by-Four", [324] = "Sledgehammer", [342] = "Water Pipe", [404] = "Umbrella",
	[409] = "Devil Fork", [410] = "Pinky Wand", [346] = "Dead Rat", [358] = "Banana", [372] = "Kick Me", [325] = "Band Ball", [437] = "Skateboard"}
local LEFT, CROSS, CIRCLE, L1, R1, OPEN_MS = 0, 7, 8, 11, 13, 220
local W = {pick = {}, kept = {}}
local function weapon() return BM.num(PedGetWeapon, BM.me) or -1 end
local function ammo(g, id)
	if not AMMO[g] then return "" end
	local n = BM.num(PedGetAmmoCount, BM.me, id)
	if n and n > 0 then return "" .. math.floor(n) end
	return ""
end
local function counted(g) return AMMO[g] end
local function note() -- what he holds now goes into the wheel's store
	local id = weapon()
	if id ~= -1 and WHEEL.NAMES[id] then W.kept[id] = true end
end
local function owned() -- what he has, slot by slot
	local list, k = {}, W.kept
	for g, grp in ipairs(GROUPS) do
		list[g] = {}
		for _, id in ipairs(grp[2]) do
			local has = id == -1 or id == weapon() or BM.yes(PlayerHasWeapon, id)
			if has and id ~= -1 and not counted(g) then k[id] = true end
			if counted(g) then k[id] = nil end -- the game keeps these itself
			if has or k[id] then table.insert(list[g], id) end
		end
	end
	return list
end
local function slotOf(id) for g, grp in ipairs(GROUPS) do for _, w in ipairs(grp[2]) do if w == id then return g end end end return 1 end
local function chosen(g) local l = W.have[g] return l[math.min(W.pick[g] or 1, table.getn(l))] end
local function equip(id)
	local was = weapon()
	if id == nil or id == was then return end
	note()
	if id == -1 then BM.try(PedSetWeapon, BM.me, -1, 0)
	else
		local n = BM.yes(PlayerHasWeapon, id) and BM.num(PedGetAmmoCount, BM.me, id) or 1
		BM.try(PedSetWeapon, BM.me, id, math.max(1, math.floor(n)))
	end
	W.last = was
end
function WHEEL.open() return W.open ~= nil end
local function close(take)
	if not W.open then return end
	local id = take and chosen(W.at)
	W.open, W.aimed = nil, nil
	BM.try(PlayerSetControl, 1)
	if id then equip(id) BM.try(SoundPlay2D, "ButtonUp") end
end
local function stick(id) local ok, v = pcall(GetStickValue, id, 0) if ok and type(v) == "number" then return v end return 0 end
local function show(now)
	if W.sendT and now < W.sendT and W.sendT - now < 1000 then return end
	W.sendT = now + 80
	local g = W.at
	local id, n = chosen(g), table.getn(W.have[g])
	local more = ""
	if n > 1 then more = "Circle, L / R: " .. math.min(W.pick[g] or 1, n) .. " of " .. n end
	if not HUD.there() then BM.send("I" .. GROUPS[g][1] .. ": " .. WHEEL.NAMES[id] .. "  " .. more .. "|Right stick: slot   Cross or let go: take it") return end
	local s = "V " .. (g - 1)
	for i = 1, 8 do
		local w = W.have[i][1]
		if i == g then w = id end
		if w and (i == 1 or w ~= -1) then s = s .. "|" .. WHEEL.NAMES[w] .. "|" .. ammo(i, w) else s = s .. "||" end
	end
	s = s .. "|" .. more
	for i = 1, 8 do s = s .. "|" .. GROUPS[i][1] end
	BM.send(s)
end
function WHEEL.update(now, can)
	local hold = BM.down(LEFT)
	if W.wait then -- taken with Cross or the stick: nothing more until D-pad Left is let go
		if not hold or not can then W.wait = nil end
		return
	end
	if W.open and (not can or not hold) then close(can) W.t = nil return end
	if not can then W.t = nil return end
	if not W.open and (not W.noted or now - W.noted > 500 or now < W.noted) then W.noted = now note() end
	if hold then
		if not W.t then W.t, W.circle = now, BM.down(CIRCLE) or BM.down(L1) or BM.down(R1) end
		if not W.open and now - W.t > OPEN_MS and now >= W.t then
			W.have = owned()
			W.at = slotOf(weapon())
			W.open, W.cross = true, BM.down(CROSS)
			BM.try(PlayerSetControl, 0)
		end
	elseif W.t then -- a quick tap: the weapon before
		W.t = nil
		if W.last and (W.last == -1 or BM.yes(PlayerHasWeapon, W.last) or W.kept[W.last]) then
			local id = W.last
			equip(id)
			UI.toast(WHEEL.NAMES[id] or "Weapon", "", "gold")
		end
	end
	if not W.open then return end
	local x, y = -stick(18), stick(19) -- right and up
	if math.abs(stick(16)) + math.abs(stick(17)) > math.abs(x) + math.abs(y) then x, y = -stick(16), stick(17) end
	if x * x + y * y > 0.3 then
		local a = math.atan2(x, y) / (2 * math.pi) * 8 -- 0 at the top, going clockwise
		W.at = math.mod(math.floor(a + 0.5) + 8, 8) + 1
	end
	-- the right stick: pointed at a slot and let go takes what is chosen there
	local rs = stick(18) * stick(18) + stick(19) * stick(19)
	if rs > 0.4 then W.aimed = true elseif W.aimed and rs < 0.05 then close(true) W.t, W.wait = nil, true return end
	local cr = BM.down(CROSS)
	if cr and not W.cross then close(true) W.t, W.wait = nil, true return end
	W.cross = cr
	-- through the weapons of one slot: Circle or R forward, L back
	local fw, bk = BM.down(CIRCLE) or BM.down(R1), BM.down(L1)
	local c = fw or bk
	if c and not W.circle then
		local n, i = table.getn(W.have[W.at]), math.min(W.pick[W.at] or 1, table.getn(W.have[W.at]))
		if n > 1 then
			if bk then i = i - 1 if i < 1 then i = n end else i = math.mod(i, n) + 1 end
			W.pick[W.at] = i BM.try(SoundPlay2D, "ButtonDown")
		end
	end
	W.circle = c
	show(now)
end
