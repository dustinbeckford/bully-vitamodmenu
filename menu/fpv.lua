-- BULLY MODERN - first person. The same file runs on the PC and on the PS Vita; what differs comes in through FPV.start(env).
-- The view belongs to the right stick alone. It never follows the way Jimmy faces: the game moves him by the camera, so a camera that
-- follows him turns him, which turns the camera, and so on. He follows the view instead, as soon as he stands still.
-- env: S  me()  look() = right stick, left and up positive  mouse() = movement to the right and down, or nil  walking()  riding()
--   target() = whom he is locked on to  busy() = an attack or so, when he must not be turned  frozen() = a menu is open  away() = not now
FPV = {FOVS = {60, 65, 70, 75, 80, 85, 90, 100}, SPEEDS = {0.4, 0.6, 0.8, 1, 1.25, 1.5, 2}, HEADS = {"Steady", "Natural"}}
local PI = math.pi
local TURN, TILT, DEAD = 2.7, 1.8, 0.14 -- rad/s with the stick all the way; how far it may lean by itself
local BACK_MS = 1500 -- in a vehicle the view goes back to the road after this
local E, V

local function wrap(a) while a > PI do a = a - 2 * PI end while a < -PI do a = a + 2 * PI end return a end
local function near(dt, k) return math.min(1, dt * k) end
-- small movements are fine, large ones fast
local function curve(v)
	local a = math.abs(v)
	if a < DEAD then return 0 end
	a = math.min(1, (a - DEAD) / (0.96 - DEAD))
	a = a * (0.35 + 0.65 * a)
	if v < 0 then return -a end
	return a
end
local function body(show)
	local a = 0
	if show then a = 255 end
	pcall(PedSetAlpha, E.me(), a, true)
end
local function face(yaw) pcall(PedFaceHeading, E.me(), math.mod(math.deg(yaw) + 720, 360), 0) end

function FPV.start(env) E = env end
function FPV.on() return V ~= nil end
function FPV.yaw() return V and V.yaw end
function FPV.stop()
	if not V then return end
	local v = V
	V = nil
	if v.hidden then body(true) end
	pcall(CameraReturnToPlayer)
	pcall(CameraDefaultFOV)
end
-- where his eyes are, seen from where he stands
local function eyes(x, y, z)
	local ok, hx, hy, hz = pcall(PedGetHeadPos, E.me())
	if not ok or type(hx) ~= "number" or type(hz) ~= "number" then return 0, 0, 1.55 end
	hx, hy, hz = hx - x, hy - y, hz - z
	if hx * hx + hy * hy + hz * hz > 9 then return 0, 0, 1.55 end
	return hx, hy, hz
end
function FPV.update(now)
	local S = E.S
	if not S.fp or E.away() or type(CameraSetXYZ) ~= "function" then FPV.stop() return end
	local x, y, z = PlayerGetPosXYZ()
	local hx, hy, hz = eyes(x, y, z)
	local dir, riding = PedGetHeading(E.me()), E.riding()
	local v = V
	if not v then
		v = {yaw = wrap(dir), pitch = 0, rx = 0, ry = 0, hx = hx, hy = hy, hz = hz, last = now, lookT = 0, off = 0}
		V = v
	end
	local dt = math.max(0, math.min(0.1, (now - v.last) / 1000))
	v.last = now
	-- looking around
	local tx, ty, mx, my = 0, 0, nil, nil
	if not E.frozen() then
		tx, ty = E.look()
		tx, ty = curve(tx), curve(ty)
		mx, my = E.mouse()
	end
	if math.abs(tx) > 0.95 then v.full = math.min(1, (v.full or 0) + dt * 2) else v.full = 0 end -- held all the way: faster, to turn round
	v.rx, v.ry = v.rx + (tx - v.rx) * near(dt, 22), v.ry + (ty - v.ry) * near(dt, 22)
	local speed = S.fp_speed * S.fp_fov / 75 -- zoomed in is slower
	local yaw, up = v.rx * TURN * speed * (1 + 0.6 * v.full) * dt, v.ry * TILT * speed * dt
	if mx and (mx ~= 0 or my ~= 0) then yaw, up = yaw - mx * 0.0016 * S.fp_speed, up - my * 0.0016 * S.fp_speed end
	if S.fp_invert then up = -up end
	if tx ~= 0 or ty ~= 0 or mx and (mx ~= 0 or my ~= 0) then v.lookT = now end
	v.pitch = math.max(-1.25, math.min(1.2, v.pitch + up))
	local foe = not riding and E.target()
	if riding then -- the road ahead, and a look to the sides and back
		if not v.riding then v.off, v.car = wrap(v.yaw - dir), dir end
		v.car = wrap(v.car + wrap(dir - v.car) * near(dt, 14))
		v.off = math.max(-2.7, math.min(2.7, v.off + yaw))
		if now - v.lookT > BACK_MS or not v.riding then v.off, v.pitch = v.off * (1 - near(dt, 4)), v.pitch * (1 - near(dt, 4)) end
		v.yaw = wrap(v.car + v.off)
	else
		local ok, px, py, pz
		if foe then ok, px, py, pz = pcall(PedGetPosXYZ, foe) end
		if ok and px and (px - x) * (px - x) + (py - y) * (py - y) > 0.09 then -- eyes on the opponent; the stick goes to the next one
			local d = math.sqrt((px - x) * (px - x) + (py - y) * (py - y))
			v.yaw = wrap(v.yaw + wrap(math.atan2(x - px, py - y) - v.yaw) * near(dt, 9))
			v.pitch = v.pitch + (math.max(-0.7, math.min(0.5, math.atan2(pz - z - 0.35, d))) - v.pitch) * near(dt, 6)
		else
			v.yaw = wrap(v.yaw + yaw)
			-- he turns with the view while he stands, so that what he does next goes that way
			local far = math.abs(wrap(v.yaw - dir))
			if E.walking() or E.busy() or E.frozen() then v.turnT = now + 150
			elseif now > (v.turnT or 0) and (far > 0.7 or far > 0.15 and now - v.lookT > 200) then v.turnT = now + 100 face(v.yaw) end
		end
	end
	v.riding = riding
	-- the head shakes with every step: only its slow movements count. In a vehicle it is fixed to the seat
	local k = 5
	if S.fp_head == "Natural" then k = 22 end
	if riding then k = 1000 end
	v.hx, v.hy, v.hz = v.hx + (hx - v.hx) * near(dt, k), v.hy + (hy - v.hy) * near(dt, k), v.hz + (hz - v.hz) * near(dt, k)
	if S.fp_body == (v.hidden == true) then v.hidden = not S.fp_body body(S.fp_body) end
	local fx, fy, cp, sp = -math.sin(v.yaw), math.cos(v.yaw), math.cos(v.pitch), math.sin(v.pitch)
	local out = 0.18 - math.min(0, sp) * 0.12 -- in front of the face, more so looking down
	local cx, cy, cz = x + v.hx + fx * out, y + v.hy + fy * out, z + v.hz + 0.06
	if v.fov ~= S.fp_fov or now > (v.fovT or 0) then v.fov, v.fovT = S.fp_fov, now + 1000 pcall(CameraSetFOV, S.fp_fov) end
	pcall(CameraSetXYZ, cx, cy, cz, cx + fx * cp * 5, cy + fy * cp * 5, cz + sp * 5)
end
