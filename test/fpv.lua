-- The first-person camera by itself, with Jimmy moved the way the game does it: the stick counts from the camera.
--   vluac -r test/fpv.lua [path of fpv.lua]
local T, J, ST, CAM, alpha, back = 0, nil, {}, nil, 255, 0
local DT = 33
local S = {fp = true, fp_fov = 75, fp_speed = 1, fp_invert = false, fp_head = "Steady", fp_body = true}
local mode = {}
local function wrap(a) while a > math.pi do a = a - 2 * math.pi end while a < -math.pi do a = a + 2 * math.pi end return a end
PlayerGetPosXYZ = function() return J.x, J.y, J.z end
PedGetHeading = function() return J.h end
PedGetHeadPos = function() local bob = 0.06 * math.sin(T / 60) return J.x - math.sin(J.h) * 0.12, J.y + math.cos(J.h) * 0.12, J.z + 1.55 + (J.v > 0 and bob or 0) end
PedFaceHeading = function(p, d) assert(d >= 0 and d <= 360, d) J.want = math.rad(d) J.faced = (J.faced or 0) + 1 end
PedGetPosXYZ = function() return mode.fx, mode.fy, J.z end
PedSetAlpha = function(p, a) alpha = a end
CameraSetXYZ = function(x, y, z, a, b, c) CAM = {x = x, y = y, z = z, yaw = math.atan2(x - a, b - y), pitch = math.asin((c - z) / 5)} assert(x == x and c == c) end
CameraReturnToPlayer = function() back = back + 1 end CameraDefaultFOV = function() end CameraSetFOV = function(v) mode.fov = v end
assert(loadfile("menu/fpv.lua"))()
FPV.start({S = S, me = function() return 0 end, look = function() return ST.rx or 0, ST.ry or 0 end, mouse = function() return mode.mx, mode.my end,
	walking = function() return math.abs(ST.lx or 0) + math.abs(ST.ly or 0) > 0.25 end, riding = function() return mode.car end, target = function() return mode.foe end,
	busy = function() return mode.busy end, frozen = function() return mode.menu end, away = function() return mode.away end})
local function frame()
	T = T + DT
	local lx, ly, dt = ST.lx or 0, ST.ly or 0, DT / 1000
	if mode.car then J.h = wrap(J.h + (mode.steer or 0) * dt)
	elseif math.abs(lx) + math.abs(ly) > 0.25 then -- left and up are positive
		local go = wrap(CAM.yaw + math.atan2(lx, ly))
		J.h = wrap(J.h + math.max(-8 * dt, math.min(8 * dt, wrap(go - J.h))))
		J.v = 4 J.x, J.y = J.x - math.sin(J.h) * 4 * dt, J.y + math.cos(J.h) * 4 * dt
		J.want = nil
	else
		J.v = 0
		if J.want then local d = wrap(J.want - J.h) J.h = wrap(J.h + math.max(-10 * dt, math.min(10 * dt, d))) if math.abs(d) < 0.02 then J.want = nil end end
	end
	FPV.update(T)
end
local function run(ms, st) ST = st or {} local e = T + ms while T < e do frame() end ST = {} end
local function new(h) FPV.stop() mode = {} T = T + 5000 J = {x = 10, y = 20, z = 6, h = h or 0, v = 0} run(100) end
local function deg(a) return math.deg(wrap(a)) end
local function is(a, b, e, what) if math.abs(deg(a - b)) > e then error(what .. ": " .. deg(a) .. " instead of " .. deg(b), 2) end end
for _, dt in ipairs({16, 33, 50}) do DT = dt
	-- the stick walks, the view stays: ahead, sideways, back. (The old camera spun in circles here.)
	for _, w in ipairs({{0, 1, 0}, {1, 0, 90}, {-1, 0, -90}, {0, -1, 180}, {0.7, 0.7, 45}}) do
		new(1) local x, y = J.x, J.y run(3000, {lx = w[1], ly = w[2]})
		is(CAM.yaw, 1, 1, "the view stays") is(J.h, 1 + math.rad(w[3]), 2, "walks that way")
		is(math.atan2(x - J.x, J.y - y), 1 + math.rad(w[3]), 12, "in a straight line")
	end
	-- all the way round, at the same speed whatever the frame rate, both ways; small pushes are slow
	new() run(1000, {rx = 1}) local a = deg(CAM.yaw) run(400) local quick = wrap(CAM.yaw) new() run(1000, {rx = -1}) assert(a > 90 or a < -90, a) print("turns", dt, a, deg(CAM.yaw))
	new() run(1000, {rx = 0.4}) assert(deg(CAM.yaw) > 10 and deg(CAM.yaw) < 45, "fine " .. deg(CAM.yaw)) new() run(1000, {rx = 0.1}) is(CAM.yaw, 0, 0.01, "dead zone")
	-- up, down, inverted, limits
	new() run(400, {ry = 1}) assert(CAM.pitch > 0.3) run(5000, {ry = 1}) assert(CAM.pitch < 1.25) run(5000, {ry = -1}) assert(CAM.pitch > -1.3 and CAM.pitch < -1.1)
	S.fp_invert = true new() run(400, {ry = 1}) assert(CAM.pitch < -0.3) S.fp_invert = false
	-- he turns with the view when he stands, and the view stays put meanwhile; not while he fights
	new() run(700, {rx = 1}) local yaw = CAM.yaw run(1500) is(J.h, CAM.yaw, 10, "turns with the view") is(CAM.yaw, yaw, 25, "and the view rests")
	new() mode.busy = true run(700, {rx = 1}) run(1500) assert(not J.faced, "not in a fight")
	-- walking on while looking around changes the way
	new() run(2000, {ly = 1, rx = 0.5}) is(J.h, CAM.yaw, 12, "goes where he looks")
	-- steps: the head goes 12 cm up and down, the steady view hardly
	local function shake() new() run(1000, {ly = 1}) local lo, hi = 99, -99 ST = {ly = 1} for i = 1, 60 do frame() lo = math.min(lo, CAM.z) hi = math.max(hi, CAM.z) end ST = {} return hi - lo end
	local steady = shake() S.fp_head = "Natural" local natural = shake() S.fp_head = "Steady" assert(steady < 0.05 and natural > steady * 1.5, steady .. " " .. natural) print("shake", steady, natural)
	-- the eyes are never behind the head, whichever way he runs
	for _, w in ipairs({{0, 1}, {1, 0}, {0, -1}}) do new() run(2000, {lx = w[1], ly = w[2]}) local hx, hy = PedGetHeadPos() local fx, fy = -math.sin(CAM.yaw), math.cos(CAM.yaw) local out = (CAM.x - hx) * fx + (CAM.y - hy) * fy assert(out > 0.1 and out < 0.35, out) end
	-- driving: the road ahead, a look back, and the road again
	new() mode.car = true run(500) mode.steer = 1 run(3000) is(CAM.yaw, J.h, 6, "looks ahead") mode.steer = 0 run(1500, {rx = 1}) assert(math.abs(deg(CAM.yaw - J.h)) > 120, "look back") run(4000) is(CAM.yaw, J.h, 2, "back to the road")
	mode.car = false run(200) is(CAM.yaw, J.h, 4, "getting out")
	-- locked on: eyes on him, also when he is behind
	new() mode.foe, mode.fx, mode.fy = 5, J.x + 2, J.y - 2 run(1200) is(CAM.yaw, math.atan2(-2, -2), 3, "on the opponent") mode.foe = nil local y0 = CAM.yaw run(500) is(CAM.yaw, y0, 1, "stays when it is over")
	-- a menu: the picture stays and nothing reacts; gone: the game has its camera back
	new() mode.menu = true run(800, {rx = 1, ry = 1}) is(CAM.yaw, 0, 0.1, "menu") mode.menu = nil
	S.fp_body = false run(100) assert(alpha == 0) local b = back mode.away = true run(100) assert(alpha == 255 and back == b + 1 and not FPV.on()) run(100) assert(back == b + 1) mode.away = nil S.fp_body = true run(100) assert(FPV.on() and alpha == 255)
	-- mouse: the same way for the same movement, whatever the frame rate
	new() local n = math.floor(960 / dt) mode.mx, mode.my = 480 / n, 0 for i = 1, n do frame() end mode.mx = nil assert(CAM.yaw < -0.7 and CAM.yaw > -0.82, CAM.yaw)
end
print("first person ok")
