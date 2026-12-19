-- BULLY MODERN for PS Vita - Jimmy's own vehicles: they stay where he leaves them, with paint and tuning.
GARAGE = {}
local try, yes, num, is, whole, notify = BM.try, BM.yes, BM.num, BM.is, BM.whole, BM.notify
local get, set, dollars, pay, give, perk = LIFE.get, LIFE.set, LIFE.dollars, LIFE.pay, LIFE.give, LIFE.perk
local function place() local x, y, z = PlayerGetPosXYZ() return x, y, z end
-- model, name, price in dollars (nil: cannot be bought). Place in the store: 292 + 8 * n: model, x, y, z (tenths), heading, colour + 1, tuning
local MODELS = {
	{272, "BMX racer", 60}, {273, "Retro bike", 25}, {274, "Old BMX", 15}, {277, "Bike", 20}, {278, "Custom bike", 70}, {279, "Banana bike", 30},
	{280, "Mountain bike", 45}, {281, "Old lady's bike", 15}, {282, "Racing bike", 80}, {283, "Aqua bike", 90}, {276, "Scooter", 150},
	{289, "Go-kart", 200}, {284, "Lawn mower", 120}, {286, "Taxi", 400}, {296, "Domestic sedan", 350}, {292, "Foreign sedan", 450},
	{293, "Green sedan", 350}, {294, "Station wagon", 300}, {297, "Pickup truck", 500}, {291, "Delivery truck", 450}, {290, "Limo", 1200},
	{275, "Police bike"}, {288, "Bulldozer"}, {295, "Police SUV"},
}
local TUNES, MOST = {"t_top", "t_acc", "t_grip", "t_brake", "t_steer"}, 12
local live, G = {}, {t = 0} -- vehicle by place
local function model(id) for _, m in ipairs(MODELS) do if m[1] == id then return m end end end
local function base(n) return 292 + 8 * n end
local function owned(n) return get(base(n), 0) > 0 end
local function mine() local t = {} for n = 1, MOST do if owned(n) then table.insert(t, n) end end return t end
local function space() return get(105, 4) end
local function nameOf(n) local m = model(get(base(n), 0)) return m and m[2] or "Vehicle" end
local function fee(cents) return math.floor(cents * (1 - 0.5 * perk("wheels")) * (1 - TOGETHER.perk("cars"))) end
local function sitting()
	if not is(PlayerIsInAnyVehicle) then return nil end
	local v = num(VehicleFromDriver, BM.me)
	if v and v >= 0 and yes(VehicleIsValid, v) then return v end
end
local function current()
	local v = sitting()
	if v then for n, h in pairs(live) do if h == v then return n, v end end end
	return nil, v
end
local function tuneCode() -- five steps of STREET.STEPS in one number
	local c = 0
	for _, k in ipairs(TUNES) do
		local at = 1
		for i, v in ipairs(STREET.STEPS) do if v == BM.S[k] then at = i end end
		c = c * 9 + at
	end
	return c
end
local function setTune(c)
	for i = 5, 1, -1 do
		BM.S[TUNES[i]] = STREET.STEPS[math.mod(c, 9)] or 1
		c = math.floor(c / 9)
	end
end
local PLAIN = 7381 -- 11111 with nine as the base: everything standard
local function store(n, at, v)
	v = whole(v)
	if get(base(n) + at, 0) ~= v then set(base(n) + at, v) end
end
local function remember(n, v)
	local ok, x, y, z = try(VehicleGetPosXYZ, v)
	if not ok or not x or AreaGetVisible() ~= 0 then return end
	store(n, 1, x * 10) store(n, 2, y * 10) store(n, 3, z * 10)
	store(n, 4, math.deg(PedGetHeading(BM.me)))
end
local function slot()
	if table.getn(mine()) >= space() then notify("No space left: sell one or rent more") return nil end
	for n = 1, MOST do if not owned(n) then return n end end
end
local function register()
	local known, v = current()
	if not v then notify("Get in a vehicle first") return end
	if known then notify("The " .. nameOf(known) .. " is yours already") return end
	if not BM.free() then return end
	local m = model(num(VehicleGetModelId, v))
	if not m then notify("This one can't be registered") return end
	local n = slot()
	if not n or not pay(fee(2000)) then return end
	set(base(n), m[1])
	store(n, 5, G.paint and G.paint.veh == v and G.paint.color + 1 or 0)
	store(n, 6, tuneCode())
	remember(n, v)
	live[n] = v
	G.car, G.old = n, tuneCode()
	try(VehicleSetOwner, v, BM.me)
	LIFE.earn(50)
	UI.toast(m[2] .. " is yours", "It stays wherever you leave it", "gold")
end
function GARAGE.painted(v, color)
	G.paint = {veh = v, color = color}
	for n, h in pairs(live) do if h == v then store(n, 5, color + 1) end end
end
local function make(n, up)
	local b = base(n)
	try(VehicleRequestModel, get(b, 0))
	local v = num(VehicleCreateXYZ, get(b, 0), get(b + 1, 0) / 10, get(b + 2, 0) / 10, get(b + 3, 0) / 10 + up)
	if not v or v == -1 then return nil end
	try(VehicleFaceHeading, v, math.mod(get(b + 4, 0) + 720, 360))
	local c = get(b + 5, 0) - 1
	if c >= 0 then try(VehicleSetColor, v, c, c) end
	try(VehicleSetOwner, v, BM.me)
	live[n] = v
	return v
end
local function putAway(n)
	local v = live[n]
	live[n] = nil
	if v and yes(VehicleIsValid, v) and not yes(PlayerIsInVehicle, v) then try(VehicleDelete, v) end
end
local function deliver(n, free)
	if not BM.free() then return end
	if AreaGetVisible() ~= 0 or is(PlayerIsInAnyVehicle) then notify("Only outdoors and on foot") return end
	if not free and not pay(fee(500)) then return end
	UI.close()
	BM.job(function()
		putAway(n)
		BM.pause(50)
		local x, y, z = place()
		local h = PedGetHeading(BM.me)
		store(n, 1, (x - math.sin(h) * 4) * 10) store(n, 2, (y + math.cos(h) * 4) * 10) store(n, 3, z * 10) store(n, 4, math.deg(h) + 90)
		for i = 1, 40 do
			if make(n, 0.4) then notify(nameOf(n) .. " is here") return end
			BM.pause(100)
		end
		notify("It couldn't be brought here: it waits at this spot")
	end)
end
local function worth(n) local m = model(get(base(n), 0)) return math.floor((m and m[3] or 100) * 40) end
UI.page("mycar", "MY VEHICLE", function()
	local n = G.look or 1
	if not owned(n) then return {UI.info("Sold")} end
	return {
		{"Bring it here", function() deliver(n) end, function() return dollars(fee(500)) end, d = "Somebody drives it to you."},
		{"Show on the map", function() BM.goal(nameOf(n), get(base(n) + 1, 0) / 10, get(base(n) + 2, 0) / 10) notify("Waypoint: " .. nameOf(n)) end, d = "The way to where it stands."},
		{"Sell it", function()
			if current() == n then notify("Get out first") return end
			local c = worth(n)
			putAway(n)
			give(c)
			set(base(n), 0)
			notify("Sold for " .. dollars(c))
		end, function() return dollars(worth(n)) end, d = "It is gone for good."}}
end)
UI.page("shop", "BUY A VEHICLE", function()
	local items = {}
	for _, m in ipairs(MODELS) do
		if m[3] then
			local e = m
			table.insert(items, {e[2], function()
				if not BM.free() then return end
				if AreaGetVisible() ~= 0 or is(PlayerIsInAnyVehicle) then notify("Only outdoors and on foot") return end
				local n = slot()
				if not n or not pay(e[3] * 100) then return end
				set(base(n), e[1])
				store(n, 5, 0) store(n, 6, PLAIN)
				LIFE.earn(40)
				deliver(n, true)
			end, function() return "$" .. e[3] end, d = "It is brought to you at once, and it is yours."})
		end
	end
	return items
end)
UI.page("garage", "MY VEHICLES", function()
	local items = {{"Register this vehicle", register, function() return dollars(fee(2000)) end, d = "Makes the car or bike you sit in yours: it stays where you leave it."},
		UI.link("Buy a vehicle", "shop", "Cars and bikes, brought to you at once."),
		{"Rent two more spaces", function()
			if space() >= MOST then notify("Twelve is the most there is") return end
			if pay(10000) then set(105, space() + 2) UI.toast("Two more parking spaces", "You can own " .. space() .. " vehicles", "gold") end
		end, function() return table.getn(mine()) .. " of " .. space() end, d = "$100 for two more vehicles."}}
	for _, n in ipairs(mine()) do
		local k = n
		table.insert(items, {nameOf(k), function() G.look = k UI.push("mycar") end, to = true, d = "Yours. Bring it here, find it, or sell it."})
	end
	return items
end)
function GARAGE.reset() live, G = {}, {t = 0} end
function GARAGE.update(now)
	if now < (G.lookT or 0) and G.lookT - now < 1000 then return end
	G.lookT = now + 200
	local c, v = current()
	if c ~= G.car then
		if c then
			if not G.car then G.old = tuneCode() end
			local t = get(base(c) + 6, 0)
			if t < PLAIN then t = PLAIN end
			setTune(t)
		elseif G.old then setTune(G.old) G.old = nil end
		G.car = c
	end
	if now < G.t and G.t - now < 2000 then return end
	G.t = now + 500
	if c then store(c, 6, tuneCode()) remember(c, v) end
	if AreaGetVisible() ~= 0 or is(AreaIsLoading) then return end
	local x, y = place()
	for n = 1, MOST do
		if owned(n) then
			local h = live[n]
			if h and not yes(VehicleIsValid, h) then live[n], h = nil, nil end
			local ex, ey = get(base(n) + 1, 0) / 10, get(base(n) + 2, 0) / 10
			local d = (ex - x) * (ex - x) + (ey - y) * (ey - y)
			if h then
				if n ~= c and d > 12100 then putAway(n) end
			elseif d < 4225 and d > 9 and not is(MissionActive) then
				local ok, there = try(VehicleFindInAreaXYZ, ex, ey, get(base(n) + 3, 0) / 10, 2.5) -- nobody else's vehicle on the spot
				if not (ok and type(there) == "table" and next(there)) then make(n, 0.2) end
				return -- one at a time
			end
		end
	end
end
