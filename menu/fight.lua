-- Optional: "Brawling Style", a PC mod that gives Jimmy moves from the other fighters. tools/build.py adds it from
-- your own copy of that mod (--brawl); the menu then shows a switch for it. The mod is a changed STimeCycle script,
-- and that script's normal work goes on in the game's own one: only the fighting part is used here, under control of
-- shared.bmFight (false = off, true = on; nil = not there, the menu shows no switch).
function main()
	shared.bmFight = false
	while not shared.bmFight do Wait(500) end
	ImportScript("BMBrawl.lua")            -- defines main (loads the animations), Counter (the moves) and their helpers
	local env = getfenv(1)
	local setup, moves, here = main, Counter, {}
	for _, n in ipairs({"FrontPedIsHitByPlayer", "PlayerForceActionNode"}) do here[n] = env[n] end
	here.CreateThread = function() end     -- its threads are started below instead
	here.LoadAnimationGroup = function(name) LoadAnimationGroup(name) Wait(50) end -- not all 48 in one frame
	here.PedIsValid = function(p) return shared.bmFight and p ~= nil and PedIsValid(p) end -- switched off: no target, no moves
	here.PedGetTargetPed = function(p) return shared.bmFight and PedGetTargetPed(p) or -1 end
	setmetatable(here, {__index = env})
	setfenv(setup, here)
	setfenv(moves, here)
	for _, n in ipairs({"FrontPedIsHitByPlayer", "PlayerForceActionNode"}) do if here[n] then setfenv(here[n], here) end end
	setup()
	shared.bmFightReady = true
	moves()
end
