-- people, crew, bribes, speedometer, tuning and crashes (menu/street.lua) in a mock game. Run from the repository root:
--   tools/vluac.exe -r test/street.lua
local f = assert(io.open('menu/street.lua', 'r')) local SRC = f:read('*a') f:close()
local strfind = string.find
local T, LOG, NOTE = 100000, {}, nil
local function L(...) local s = '' for i = 1, arg.n do s = s .. tostring(arg[i]) .. ' ' end table.insert(LOG, s) end
local W = {x = 0, y = 0, z = 5, hp = 100, pts = 0, money = 5000, mission = false, hold = false, veh = nil, target = nil}
local P = {} -- people: k faction, x, y, hp, att, target, fight
local function man(id, k, x, y, att) P[id] = {k = k, x = x, y = y, hp = 100, att = att or 2} return P[id] end
GetTimer = function() return T end
PlayerGetPosXYZ = function() return W.x, W.y, W.z end
PlayerGetHealth = function() return W.hp end PlayerSetHealth = function(v) W.hp = v end
PlayerGetMoney = function() return W.money end
PlayerAddMoney = function(v, show) assert(show == false) W.money = W.money + v end
PlayerGetPunishmentPoints = function() return W.pts end PlayerSetPunishmentPoints = function(v) W.pts = v end
PlayerIsInAnyVehicle = function() return W.veh ~= nil end MissionActive = function() return W.mission end
PedFindInAreaXYZ = function(x, y, z, r) local t = {true} for id, p in pairs(P) do if (p.x - x) ^ 2 + (p.y - y) ^ 2 < r * r then table.insert(t, id) end end return unpack(t) end
PedIsValid = function(p) return p == 0 or P[p] ~= nil end PedIsDead = function(p) return p ~= 0 and P[p].hp <= 0 end
PedGetHealth = function(p) return P[p].hp end PedGetMaxHealth = function() return 100 end PedSetHealth = function(p, v) P[p].hp = v end
PedGetPosXYZ = function(p) return P[p].x, P[p].y, 5 end PedSetPosXYZ = function(p, x, y) P[p].x, P[p].y = x, y L('put', p) end
PedGetHeading = function() return 0 end PedGetFaction = function(p) return P[p].k end
PedIsInCombat = function(p) if p == 0 then return W.fight or false end return P[p].fight or false end
PedGetTargetPed = function(p) if p == 0 then return W.target or -1 end return P[p].target or -1 end
PedIsInAnyVehicle = function() return false end
PedIsPlaying = function(p, n) local at if p == 0 then at = W.node else at = P[p].node end return at ~= nil and strfind(at, n, 1, true) == 1 end
AreaGetVisible = function() return 0 end MinigameIsActive = function() return false end
PedGetWeapon = function() return -1 end PedFaceObject = function() end
PedGetPedToTypeAttitude = function(p, t) assert(t == 13) return P[p].att end
PedSetPedToTypeAttitude = function(p, t, a) assert(t == 13) P[p].att = a end
PedRecruitAlly = function(a, b) L('recruit', a, b) end PedDismissAlly = function(a, b) L('dismiss', a, b) end
PedSetAllyAutoEngage = function() end PedMakeAmbient = function(p) L('ambient', p) end
PedAttack = function(a, b) L('attack', a, b) end PedFlee = function(a) L('flee', a) end
PedMoveToXYZ = function(p, how, x, y) L('goes', p, x, y) end PedCanSeeObject = function(p) return P[p].sees or false end
PedOverrideStat = function(p, s, v) L('stat', p, s, v) end PedSetActionNode = function(p, n) L('node', p, n) if not strfind(n, "Nemesis", 1, true) and not strfind(n, "Breaker", 1, true) then L('down', p) end end
PedClearObjectives = function(p) L('clear', p) end PedClearHasAggressed = function() end AreaResetPunishmentAlertLevels = function() end
SoundPlay2D = function() end SoundPlayAmbientSpeechEvent = function() end
VehicleGetModelId = function() return 286 end VehicleGetPosXYZ = function() return W.x, W.y, W.z end
VehicleGetHealth = function() return 800 end VehicleSetColor = function(v, a, b) L('colour', a, b) end
string = {find = function(a, b) return strfind(a, b, 1, true) end} -- the Vita has hardly more than this
assert(loadstring(SRC, 'street'))()
COMBAT = {tree = function() end}
local S = {} for k, v in pairs(STREET.DEFAULTS) do S[k] = v end
STREET.start({S = S, notify = function(s) NOTE = s end, me = function() return 0 end, lesson = function() return W.lesson end, cross = function() return W.cross end, free = function() return not W.mission end,
	hold = function() return W.hold end, sit = function() return W.veh, W.veh ~= nil end, tune = function(...) L('tune', unpack(arg)) end})
local function run(ms) for i = 1, ms / 33 do T = T + 33 STREET.update(T) end end
local function has(w) for _, s in ipairs(LOG) do if strfind(s, w, 1, true) then return true end end return false end
local function want(w) assert(has(w), 'no "' .. w .. '" in: ' .. table.concat(LOG, '| ')) end
local function note(w) assert(NOTE and strfind(NOTE, w, 1, true), 'expected "' .. w .. '", got ' .. tostring(NOTE)) NOTE = nil end
local function hold() W.hold = true run(800) W.hold = false run(100) end
math.randomseed(3)

-- crew: hold to recruit, price, attitude, order, limit, sending home
hold() note('No student') man(1, 1, 2, 0) hold() note('Nerd joins you for $5') assert(W.money == 4500) want('recruit 0 1') assert(P[1].att == 4)
man(2, 4, 1, 0, 3) hold() note('Greaser joins you') assert(W.money == 4500, 'a friend costs nothing') want('recruit 1 2')
man(3, 5, 1, 0, 0) hold() note("can't stand you") P[3].att = 2 W.money = 100 hold() note('wants $10') W.money = 5000 hold() want('recruit 2 3') note('joins')
man(4, 2, 1, 0) hold() note('full') assert(STREET.crewSize() == 3)
W.hold = true run(4000) W.hold = false run(100) assert(STREET.crewSize() == 3)
LOG = {} P[2].hp = 0 run(1300) note('knocked out') want('dismiss 1 2') want('dismiss 2 3') want('recruit 1 3') assert(P[2].att == 3 and STREET.crewSize() == 2)
P[1] = nil LOG = {} run(1300) note('lost') want('recruit 0 3')
-- they fight whom Jimmy fights, and catch up with him
man(9, 2, 3, 0) W.target, W.fight = 9, true LOG = {} run(1300) want('attack 3 9') LOG = {} STREET.attack() want('attack 3 9') note('get them') W.target, W.fight = nil, nil
P[9] = nil P[4] = nil P[2] = nil W.x = 200 LOG = {} run(1300) want('put 3') assert(P[3].x > 190)
LOG = {} STREET.dismiss() want('dismiss 0 3') want('ambient 3') note('goes home') assert(STREET.crewSize() == 0 and P[3].att == 2)
hold() assert(STREET.crewSize() == 1) W.mission = true run(700) assert(STREET.crewSize() == 0, 'missions bring their own people') W.mission = false P = {} W.x = 0 NOTE = nil

-- bribes
STREET.bribeNearest() note('No prefect') man(5, 0, 2, 0, 1) W.pts = 300 W.money = 100 hold() note('not enough') assert(W.pts == 300)
local paid, refused = 0, 0
for i = 1, 60 do
	W.money, W.pts = 100000, 150 STREET.bribeNearest()
	if W.money < 100000 then paid = paid + 1 assert(W.pts == 0 and P[5].att == 3 and 100000 - W.money == 1200, 100000 - W.money) note('look the other way')
		W.pts = 100 run(1300) assert(W.pts == 0, 'small things are overlooked') W.pts = 250 run(1300) assert(W.pts == 250, 'serious ones are not')
		STREET.bribeNearest() note('Already paid') run(46000) assert(P[5].att == 1, 'and then it is over')
	else refused = refused + 1 note('Refused') assert(W.pts == 200) STREET.bribeNearest() note('Not again') end
	run(310000)
end
print('bribes: paid', paid, 'refused', refused) assert(refused > 0 and paid > refused * 3)
P[5].k = 8 STREET.bribeNearest() note('No prefect') P = {}

-- authorities: what one sees the others are told, but only the place; nobody reads minds
W.pts = 0 run(30000) man(5, 0, 5, 0) man(6, 7, -20, 0) LOG = {} run(3000) want('stat 5 3 17') want('stat 6 3 17') assert(not has('goes'))
W.pts = 100 run(3000) assert(not has('goes'), 'nobody saw him') P[5].sees = true run(3000) want('goes 6 0 0')
P[5].sees = false W.x = 8 LOG = {} run(5000) assert(not has('8 0'), 'they go where he was seen') run(8000) LOG = {} run(5000) assert(not has('goes'), 'they give up')
S.st_smart = 'Hard' LOG = {} run(1300) want('stat 5 3 22') S.st_smart = 'Off' P[5].sees = true run(1300) LOG = {} run(9000) assert(not has('goes')) S.st_smart = 'Smart'
-- friends of the one he fights
P, W.pts, W.x = {}, 0, 0 man(1, 2, 2, 0) man(2, 2, 5, 0) man(3, 1, 5, 0) P[1].fight, P[1].target = true, 0 LOG = {} run(1500) want('attack 2 0') assert(not has('attack 3'))
S.st_people = false run(8000) LOG = {} run(9000) assert(not has('attack')) S.st_people = true P = {}

-- speedometer, tuning, crashes
assert(STREET.speedo() == nil) LOG = {} W.veh = 50 local step = 0.55 -- metres per 33 ms = 60 km/h
local function drive(ms, d) for i = 1, ms / 33 do W.x = W.x + d run(33) end end
drive(4000, step) local v, u, h = STREET.speedo() assert(math.abs(v - 60) < 4 and u == 'km/h' and h == 80, v) S.st_speedo = 'mph' v, u = STREET.speedo() assert(math.abs(v - 37) < 3 and u == 'mph')
S.st_speedo = 'Off' assert(not STREET.speedo()) S.st_speedo = 'km/h' assert(not has('tune'), 'standard: the game is left alone')
S.t_top = 1.35 S.t_grip = 1.2 drive(700, step) want('tune 61 135 100 120 100 100') local i, n = STREET.preset() assert(i == 0 and n == 'Own')
S.t_top, S.t_grip = 1, 1 LOG = {} drive(700, step) want('tune 61 100 100 100 100 100') assert(STREET.preset() == 1)
S.t_acc = 2 drive(700, step) LOG = {} W.veh = nil run(700) want('tune 61 100 100 100 100 100') S.t_acc = 1 STREET.paint(1) note('Get in') W.veh = 50 STREET.paint(4) want('colour 14 14') note('Painted: Red')
NOTE = nil drive(4000, step) W.hp = 100 assert(W.hp == 100) for d = step, 0, -step / 30 do drive(33, d) end run(1500) assert(W.hp == 100, 'braking is no crash')
drive(4000, step * 1.5) run(2000) note('Crash') assert(W.hp < 100 and W.hp > 50, W.hp) print('crash at 90 km/h leaves', W.hp)
W.hp = 100 drive(4000, step) STREET.calm(4000) run(2000) assert(W.hp == 100, 'stopped by the menu') W.hp = 8 drive(4000, step * 2) run(2000) assert(W.hp >= 6, 'never deadly')
W.hp = 100 drive(4000, step) W.x = W.x + 500 run(2000) assert(W.hp == 100, 'moved by the game')
S.st_crash = false NOTE = nil drive(4000, step) run(2000) assert(W.hp == 100) S.st_crash = true
drive(2000, step) man(7, 6, W.x + 12, 0) LOG = {} drive(1500, step) want('down 7') assert(P[7].hp < 100 and P[7].hp > 0) P = {}
-- auto defence
W.veh = nil W.x = 0 W.hp = 100 run(2000) man(1, 2, 1, 0) local IDLE, HIT = '/Global/J_Melee_A/Default_KEY/Locomotion', '/Global/J_Melee_A/Offense/Short/Strikes/LightAttacks/RightHand'
local function count(w) local n = 0 for _, s in ipairs(LOG) do if strfind(s, w, 1, true) then n = n + 1 end end return n end
local function punch(ms) LOG = {} P[1].node = HIT run(66) W.hp = W.hp - 10 run(ms or 400) P[1].node = IDLE run(1500) end
P[1].node = IDLE run(1500) punch() assert(not has('node') and W.hp == 90, 'off') W.hp = 100
S.st_guard = 'Dodge' LOG = {} run(3000) assert(not has('node'), 'nobody attacks') punch() assert(count('Nemesis/Defense/Evade/') == 1 and W.hp == 100, table.concat(LOG, '|')) punch() punch() want('Evade/')
S.st_guard = 'Parry' punch() want('node 1 /Global/HitTree/Standing/BlockHits/Breaker/Breaker') want('node 0 /Global/Nemesis/Offense/Short') assert(not has('Evade') and W.hp == 100)
S.st_guard = 'Both' punch() want('Breaker') man(2, 2, 0, 1.5) P[2].node = HIT run(50) punch(1200) want('Evade/Back') P[2] = nil run(1500)
W.lesson, W.mission = true, true punch() assert(not has('node') and W.hp == 90, 'lesson') W.lesson = false W.hp = 100 punch() want('Breaker') W.mission = false
W.node = '/Global/HitTree/Standing/PostHit' punch() assert(not has('node 0')) W.node = nil W.hp = 100 P[1].x = 8 punch() assert(not has('node'), 'too far') P[1].x = 1 P[1].target = 2 punch() assert(not has('node'), 'fights somebody else') P = {} S.st_guard = 'Off'
-- by hand: Cross just when the punch comes
man(1, 2, 1, 0) P[1].target = 0 P[1].fight = true P[1].node = IDLE W.hp = 100 run(2000)
local function cross() W.cross = true run(66) W.cross = false end
LOG = {} cross() run(1500) assert(not has('node'), 'nothing to dodge')
P[1].node = HIT run(66) cross() want('Nemesis/Defense/Evade/') W.hp = 90 run(200) assert(W.hp == 100, 'dodged') P[1].node = IDLE run(1500)
LOG = {} cross() run(100) P[1].node = HIT run(66) want('Evade/') P[1].node = IDLE run(1500) -- a little early
LOG = {} W.cross = true run(1500) P[1].node = HIT run(300) assert(not has('node'), 'holding it is running, not dodging') W.cross = false P[1].node = IDLE run(1500)
 -- grabs: X dodges the attempt, or breaks the hold in its first moment; later, or a prefect's hold, stays
local TRY, HELD = '/Global/J_Melee_A/Offense/Short/Grapples/GrappleAttempt', '/Global/Actions/Grapples/Front/Grapples/Hold_Idle/RCV'
local function grab(wait) LOG = {} W.hp = 100 P[1].node = TRY run(100) P[1].node = '/Global/Actions/Grapples/Front/Grapples/Hold_Idle/GIVE' W.node = HELD run(wait) end
local function over() W.node = nil P[1].node = IDLE run(2500) end
LOG = {} P[1].node = TRY run(66) cross() want('node 0 /Global/Nemesis/Defense/Evade/') assert(not has('node 1')) over()
grab(1500) assert(not has('node'), 'not by itself') over()
grab(300) cross() want('node 1 /Global/HitTree/Standing/BlockHits/Breaker/Breaker') want('node 0 /Global/Nemesis/Defense/Evade/Back') over()
grab(1400) cross() assert(not has('node'), 'too late') over()
S.st_reverse = false P[1].k = 0 grab(300) cross() assert(not has('node'), 'prefects hold on') over() P[1].k = 2 S.st_reverse = true
LOG = {} W.node = '/Global/Actions/Grapples/Front/Grapples/Hold_Idle/GIVE' run(200) cross() assert(not has('node'), 'his own grab') over()
S.st_guard = 'Parry' LOG = {} P[1].node = TRY run(200) want('node 0 /Global/Nemesis/Defense/Evade/') assert(not has('Breaker')) over() S.st_guard = 'Off' print('grabs ok')
S.st_dodge = false LOG = {} P[1].node = HIT run(66) cross() assert(not has('node'), 'switched off') S.st_dodge = true W.hp = 100 P = {}
for i = 0, 400 do W.x = 0 run(33) end W.veh = nil
T = 500 run(3000) print('street ok')
