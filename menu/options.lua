-- BULLY MODERN for PS Vita - difficulty, the weather and the length of a day, as in the PC version's pause menu (options.lua there).
-- Its settings are in S (menu.lua) and kept with the others; OPTS.update runs every frame.
OPTS = {}
local try, yes, num, whole = BM.try, BM.yes, BM.num, BM.whole
-- {name, damage Jimmy takes, damage he deals, smarter enemies, enemy levels, prefects and police}
local LEVEL = {{"Easy", 0.5, 1.25, "Off", "Off", "Off"}, {"Normal", 1, 1, "Normal", "Normal", "Smart"},
	{"Hard", 1.5, 1, "Hard", "Hard", "Hard"}, {"Brutal", 2, 0.75, "Hard", "Hard", "Hard"}}
local KEYS = {"take", "give", "foes", "levels", "st_smart"}
OPTS.TAKE, OPTS.GIVE = {0.25, 0.5, 0.75, 1, 1.5, 2, 3}, {0.5, 0.75, 1, 1.25, 1.5, 2, 3}
OPTS.WEATHER = {"Bully's own", "Sunny", "Cloudy", "Rain", "Fog", "Bright sun", "Storm"}
OPTS.DAYS = {"Half", "Normal", "Twice as long", "4x as long", "8x as long"}
local SPEED = {Half = 2, ["Twice as long"] = 0.5, ["4x as long"] = 0.25, ["8x as long"] = 0.125}
local function difficulty()
	local S = BM.S
	for n, l in ipairs(LEVEL) do
		local same = true
		for i, k in ipairs(KEYS) do if S[k] ~= l[i + 1] then same = false end end
		if same then return n, l[1] end
	end
	return nil, "Custom"
end
local function setDifficulty(way)
	local n = difficulty()
	if not n then n = 2 else n = math.mod(n - 1 + (way or 1) + 4, 4) + 1 end
	for i, k in ipairs(KEYS) do BM.S[k] = LEVEL[n][i + 1] end
end
function OPTS.give() return BM.S.give or 1 end
UI.page("difficulty", "DIFFICULTY", function()
	return {
		{"Difficulty", function() setDifficulty(1) end, function() local _, name = difficulty() return name end, adj = setDifficulty,
			d = "Easy, Normal, Hard or Brutal: sets everything below at once. Change one of them and it says Custom."},
		UI.pick("Damage Jimmy takes", "take", OPTS.TAKE, true), UI.pick("Damage Jimmy deals", "give", OPTS.GIVE, true),
		UI.pick("Smarter enemies", "foes", {"Off", "Normal", "Hard"}), UI.pick("Enemy levels", "levels", {"Off", "Normal", "Hard"}),
		UI.pick("Prefects and police", "st_smart", STREET.SMART),
	}
end)
-- part of every loss of health is given back, or taken on top; never the last point, and a knockout still is one
local lastHp, lastT, forced, rate, giveT
local function damage(now)
	local S, hp = BM.S, num(PlayerGetHealth)
	if not hp then lastHp = nil return end
	if lastHp and now >= lastT and now - lastT < 1000 and hp > 0 and hp < lastHp and S.take ~= 1 and not S.god then
		local want = lastHp - (lastHp - hp) * S.take
		if want < 1 then want = math.min(hp, 1) end
		if try(PlayerSetHealth, want) then hp = num(PlayerGetHealth) or want end
	end
	lastHp, lastT = hp, now
end
local function weather()
	local want
	for n, name in ipairs(OPTS.WEATHER) do if n > 1 and name == BM.S.weather then want = n - 2 end end -- the game counts them from 0
	if yes(MissionActive) then want = nil end -- missions have their own
	if want then
		if forced ~= want or num(WeatherGet) ~= want then try(WeatherSet, want) end
		forced = want
	elseif forced then try(WeatherRelease) forced = nil end
end
function OPTS.update(now)
	damage(now)
	if giveT and now >= giveT and now - giveT < 1000 then return end
	giveT = now
	weather()
	local k = SPEED[BM.S.day] or 1
	if k ~= (rate or 1) then rate = k try(ClockSetTickRate, 60 * k, 30 * k) end -- 60, 30 is what the game sets when it starts
	if not BM.S.ko then try(PedSetDamageGivenMultiplier, BM.me, 2, LIFE.damage()) end
end
