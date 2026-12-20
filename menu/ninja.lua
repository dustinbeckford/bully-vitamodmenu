-- BULLY MODERN for PS Vita - what the ninja games add to the fighter controls: a substitution when R comes just too late, power that
-- is charged by hand, and heavy blows that send people sliding, into walls too. combat.lua calls what is here; COMBAT.more runs every frame.
local SPARK, BLAST = COMBAT.SPARK, COMBAT.BLAST

-- ============================================================ out of a tight spot, as in the ninja games
local HIT = "/Global/HitTree"
local MARKS, MARK_MS, LATE_MS = 4, 7000, 380
local R = {marks = MARKS} -- marks = substitutions left; hitT = since when somebody hits him; push = somebody who slides
local function fx(name, p, up)
	local x, y, z
	if p then local ok ok, x, y, z = pcall(PedGetPosXYZ, p) if not ok or not x then return end else x, y, z = PlayerGetPosXYZ() end
	BM.try(EffectCreate, name, x, y, z + (up or 1))
end
function COMBAT.marks() return R.marks end
function COMBAT.late(now, hit) -- R, a moment too late for a parry: they change places, and he stands behind them
	if not hit or not R.hitT or now - R.hitT > LATE_MS or R.marks < 1 or BM.is(MissionActive) then return end
	if (PlayerGetHealth() or 0) <= 0 then return end
	local p = FOE.near(3)[1]
	if not p then return end
	local ok, px, py, pz = pcall(PedGetPosXYZ, p)
	if not ok or not px then return end
	local x, y, z = PlayerGetPosXYZ()
	R.marks, R.markT, R.hitT = R.marks - 1, now + MARK_MS, nil
	fx(BLAST)
	if R.hp then BM.try(PlayerSetHealth, math.max(R.hp, PlayerGetHealth())) end -- the blow hit nothing but smoke
	COMBAT.free(now, 700)
	BM.try(PedSetPosXYZ, p, x, y, z) -- both places are known to have room for somebody
	BM.try(PlayerSetPosSimple, px, py, pz)
	BM.try(PedFaceObjectNow, BM.me, p, 2)
	COMBAT.dodged(now)
	FIGHT.shout("SUBSTITUTION", R.marks .. " left", 600)
end
function COMBAT.breaker(now, p) -- R + X while somebody hits him
	if not p or not COMBAT.pay(100, "A breaker") then return end
	COMBAT.free(now, 900)
	COMBAT.hurt(p, 2)
	if not BM.is(MissionActive) then BM.try(PedSetActionNode, p, HIT .. "/Standing/Melee/Generic/KNOCKDOWN/FRONTKNOCKDOWNHARD/front/front", "Act/HitTree.act") end
	FIGHT.shout("BREAKER", "", 900)
end
function COMBAT.focus(now) -- R and D-pad Up: power comes back, but he has no guard
	if not BM.down(2) or R.hitT or COMBAT.power() >= 300 then R.focusT = nil return nil end
	local dt = now - (R.focusT or now)
	R.focusT = now
	if dt < 200 then COMBAT.charge(dt * 0.03) end
	if now > (R.glowT or 0) then R.glowT = now + 150 fx(SPARK, nil, 0.3 + math.random() * 1.2) end
	return true
end

-- a stun: they stay dazed until it is over, whatever they would do; another blow that is no stun ends it (combat.lua)
local STUNNED = HIT .. "/Standing/Melee/Generic/Stunned/BODYSTUN/Stun/StunCycle/Stunned"
function COMBAT.stun(now, p, ms, word)
	if not ms or ms <= 0 then if R.stun and R.stun.p == p then R.stun = nil end return end
	if BM.is(MissionActive) then return end
	if R.stun and R.stun.p == p and R.stun.till > now + ms then return end -- a longer one goes on
	R.stun = {p = p, till = now + ms, next = now + 250}
	FIGHT.shout(word or "STUNNED", "", 700)
end
local function daze(now)
	local s = R.stun
	if now > s.till or not BM.yes(PedIsValid, s.p) or BM.yes(PedIsDead, s.p) or (BM.num(PedGetHealth, s.p) or 0) <= 0 then R.stun = nil return end
	if now < s.next then return end
	s.next = now + 200
	if not BM.yes(PedIsPlaying, s.p, HIT, true) then BM.try(PedSetActionNode, s.p, STUNNED, "Act/HitTree.act") end -- got up again too soon
end

-- a heavy blow sends them sliding; into a wall it hurts again, and they stand there dazed
local SLIDE_MS, SLIDE_STEP = 420, 0.24
function COMBAT.knock(now, p, mv)
	if not BM.S.knock or BM.is(MissionActive) or mv.throw then return end
	local x, y = PlayerGetPosXYZ()
	local ok, px, py = pcall(PedGetPosXYZ, p)
	if not ok or not px then return end
	local d = math.max(0.1, math.sqrt((px - x) * (px - x) + (py - y) * (py - y)))
	R.push = {p = p, dx = (px - x) / d, dy = (py - y) / d, v = math.min(10, 3.5 + (mv.hurt or 6) * 0.35), t = now, last = now}
end
local function slide(now)
	local s = R.push
	local valid = BM.yes(PedIsValid, s.p)
	local ok, x, y, z
	if valid then ok, x, y, z = pcall(PedGetPosXYZ, s.p) end
	if not ok or not x or now - s.t > SLIDE_MS then R.push = nil return end
	if s.x then
		local short = (s.x - x) * s.dx + (s.y - y) * s.dy -- how far he is behind where he should be
		if s.step > 0.05 and short > s.step * 0.6 then
			s.stuck = (s.stuck or 0) + 1
			if s.stuck >= 2 then
				R.push = nil
				fx("TorchImpact", s.p)
				BM.try(SoundPlay2D, "ButtonDown")
				COMBAT.hurt(s.p, 4)
				if not BM.yes(PedIsDead, s.p) and (BM.num(PedGetHealth, s.p) or 0) > 0 then
					BM.try(PedSetActionNode, s.p, STUNNED, "Act/HitTree.act")
					if BM.S.stun then COMBAT.stun(now, s.p, 1200) end
					FIGHT.shout("WALL HIT", "", 600)
				end
				return
			end
		else s.stuck = nil end
	end
	local dt = math.min(now - s.last, 60) / 1000
	s.last = now
	local step = math.min(s.v * (1 - (now - s.t) / SLIDE_MS) * dt, SLIDE_STEP)
	s.x, s.y, s.step = x + s.dx * step, y + s.dy * step, step
	BM.try(PedSetPosXYZ, s.p, s.x, s.y, z)
end
function COMBAT.more(now) -- every frame
	if R.last and now < R.last - 1000 then R = {marks = MARKS} end -- another save
	R.last = now
	local hit = COMBAT.advanced() and BM.yes(PedIsPlaying, BM.me, HIT, true)
	if hit then R.hitT = R.hitT or now else R.hitT = nil end
	if not hit and now > (R.hpT or 0) then R.hp, R.hpT = PlayerGetHealth(), now + 250 end -- what he had before the blow
	if R.marks < MARKS and now > (R.markT or 0) then R.marks, R.markT = R.marks + 1, now + MARK_MS end
	if R.push then slide(now) end
	if R.stun then daze(now) end
end
