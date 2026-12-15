local ssub, sfind, slen, sgsub = string.sub, string.find, string.len, string.gsub
-- mock game for the Vita menu (real Lua 5.0, float numbers). Run from the repository root:
--   tools/vluac.exe -r test/test.lua
local function readAll(p) local f = assert(io.open(p, 'r')) local t = f:read('*a') f:close() return t end
local MENU_SRC = readAll('menu/data.lua') .. readAll('menu/menu.lua')
T=0 PAD={} LOG={} W={area=0,x=270,y=-110,z=6.4,hp=100,pp=200,mission=false,car=false,wep=-1,owned={},cl={},ctl=1,h=10}
local function L(s) table.insert(LOG,T..' '..s) end
GetTimer=function() return T end
Wait=function(n) coroutine.yield(n) end
SLOTS={}
local function vis() local t={} for i=1,5 do local x=SLOTS[i] if x and x.e>=T then table.insert(t,ssub(x.s,4)) end end if table.getn(t)==0 then return nil end return table.concat(t,'|') end
TextClear=function() SLOTS={} end
TextPrintString=function(s,d,st) assert(st==0,'style') assert(ssub(s,1,3)=='BM:','marker') assert(slen(s)<=255,'too long '..slen(s))
 for i=1,5 do if not SLOTS[i] then SLOTS[i]={s=s,e=T+d*1000} return end end error('no free slot') end
GetStickValue=function(b,p) if PAD[b] then return 1 end return 0 end
SystemIsReady=function() return true end AreaIsLoading=function() return false end IsInTitleMenu=function() return false end GetCutsceneRunning=function() return 0 end
MissionActive=function() return W.mission end
PlayerGetHealth=function() return W.hp end PlayerSetHealth=function(v) W.hp=v end PedGetMaxHealth=function() return 200 end
PlayerGetPedIndex=function() return 0 end PlayerSetControl=function(v) W.ctl=v end SoundPlay2D=function() end
PlayerGetPosXYZ=function() return W.x,W.y,W.z end PedGetHeading=function() return 0 end AreaGetVisible=function() return W.area end
AreaTransitionXYZ=function(a,x,y,z) W.area,W.x,W.y,W.z=a,x,y,z Wait(5) L('travel '..x..' '..y) end
CameraFade=function() end WeaponRequestModel=function() end PedSetWeapon=function(p,w,a) W.wep,W.am=w,a L('weapon '..w..' x'..a) end
PedGetWeapon=function() return W.wep end PedGetAmmoCount=function() return W.am or 0 end
PlayerHasWeapon=function(w) return W.owned[w] end GiveWeaponToPlayer=function(w) W.owned[w]=true end GiveAmmoToPlayer=function() end
ClothingPlayerOwns=function(n,s) return W.cl[s..n] end ClothingGivePlayer=function(n,s) W.cl[s..n]=true end
VehicleRequestModel=function() end local tries=0
VehicleCreateXYZ=function(m) tries=tries+1 if tries<3 then return nil end L('car '..m) return 77 end VehicleIsValid=function() return true end
VehicleDelete=function() end PlayerIsInVehicle=function() return W.car end PlayerIsInAnyVehicle=function() return W.car end
PedWarpIntoCar=function(p,v) W.car=true L('in car '..v) end PedWarpOutOfCar=function() W.car=false L('out of car') end
VehicleFindInAreaXYZ=function() return nil end VehicleGetPosXYZ=function() return 1,1,1 end
PedFindInAreaXYZ=function() return true,0,5 end PedIsValid=function() return true end PedIsDead=function() return false end
EHP=50 PedGetHealth=function() return EHP end PedSetHealth=function(p,h) EHP=h L('KO') end PedGetWhoHitMeLast=function() return 0 end PedSetDamageGivenMultiplier=function(p,a,b) L('dmg '..b) end
PlayerGetPunishmentPoints=function() return W.pp end PlayerSetPunishmentPoints=function(v) W.pp=v end PlayerSetInvulnerable=function(v) W.inv=v end
PedSetEffectedByGravity=function(p,v) L('gravity '..tostring(v)) end PedSetNoDamageNextFall=function() end
PlayerAddMoney=function(v) L('money '..v) end CollectibleOnMapEnable=function() end
ClockGet=function() return W.h,0 end ClockSet=function(h) W.h=h L('clock '..h) end PauseGameClock=function() W.frz=true end UnpauseGameClock=function() W.frz=false end
WeatherSet=function(n) L('weather '..n) end WeatherRelease=function() end
CLIP=0
DONE={} IsMissionCompleated=function(m) return DONE[m] or false end MissionForceCompleted=function(m) DONE[m]=true end
ClothingGivePlayerOutfit=function(n) L('outfit '..n) end HUDPhotographySetColourUpgrade=function() end PedSetInfiniteSprint=function(p,v) W.sprint=v end
W.money=500 PlayerGetMoney=function() return W.money end PlayerAddMoney=function(v) W.money=W.money+v L('money '..v) end
CARS_NEAR=nil VehicleFindInAreaXYZ=function() return CARS_NEAR end VehicleGetModelId=function(v) return ({[50]=295,[51]=273})[v] end
local rfind, rformat = string.find, string.format
-- exactly what the mobile game has: find is a plain strstr, format formats each number argument
string = {
	find = function(t, p) assert(type(t) == "string" and type(p) == "string", "find wants two strings") return rfind(t, p, 1, true) end,
	format = function(f, ...) local o = "" for i = 1, arg.n do assert(type(arg[i]) == "number", "format only takes numbers") o = o .. rformat(f, arg[i]) end return o end,
}
assert(loadstring(MENU_SRC, 'menu'))()
local co=coroutine.create(main)
local function run(ms) local e=T+ms while T<e do local ok,w=coroutine.resume(co) if not ok then error('THREAD DIED: '..tostring(w)) end T=T+math.max(33,w or 0) end
 SCREEN=vis() if SCREEN and sfind(SCREEN,'error') then error(SCREEN) end end
local function press(b) PAD[b]=true run(40) PAD[b]=nil run(70) assert(not MISSING,MISSING) end
local U,D,LF,R,X,O=2,3,0,1,7,8
local function show(t) print('--- '..t) print(sgsub(SCREEN or '(nothing)','|','\n')) end
local function open() PAD[D]=true run(900) show1=SCREEN PAD[D]=nil run(100) end
run(3500) assert(not SCREEN) for i=1,60 do W.x=W.x+0.1 run(33) end show('boot') assert(SCREEN and sfind(SCREEN,'D%-pad')) run(3000) W.x=270
PAD[D]=true run(300) PAD[D]=nil run(100) assert(W.ctl==1,'short press opened it')
open() assert(SCREEN and sfind(SCREEN,'>')) assert(W.ctl==0) show('open') 
press(X) show('travel') press(X) press(D) show('academy') press(X) run(1500) assert(W.ctl==1) assert(math.abs(W.x-271.2)<.01)
open() press(D) press(X) show('weapons') press(D) press(X) run(500) assert(W.wep==303) press(O)
press(D) press(X) press(D) press(D) press(D) press(X) run(1500) assert(W.car) assert(W.ctl==1)
open() press(D) press(D) press(D) press(X) for i=1,5 do press(X) press(D) end show('cheats') run(1000)
assert(W.hp==200 and W.pp==0 and W.inv) EHP=40 run(400) assert(EHP==0)
W.am=2 run(1200) assert(W.am==50)
press(U) show('wrap') press(O) press(D) press(X) press(U) press(U) press(X) run(6000) show('clothes') local n=0 for _ in pairs(W.cl) do n=n+1 end print('clothes',n)
press(O) press(D) press(X) press(X) assert(W.h==11) for i=1,5 do press(D) end press(X) assert(W.frz) show('time') press(O) press(O) assert(W.ctl==1)
W.mission=true open() press(X) press(X) press(X) run(200) show('mission block') W.mission=false for i=1,5 do press(O) end assert(W.ctl==1)
-- money multiplier x2, then earning $5
open() for i=1,4 do press(D) end press(X) press(X) assert(SCREEN and sfind(SCREEN,'x2'),SCREEN) press(O) press(O)
run(500) W.money=W.money+500 run(300) assert(W.money==1500,'money '..W.money) print('money ok',W.money)
-- the menu's own gift is not multiplied
local before=W.money open() for i=1,4 do press(D) end press(X) press(D) press(X) run(1500) assert(W.money==before+10000,'gift '..W.money) press(O) press(O)
-- hobo moves
open() for i=1,4 do press(D) end press(X) press(D) press(D) press(D) press(X) assert(DONE['1_06_17'] and DONE['1_06_01'] and not DONE['C_Wrestling_1']) show('unlocks') press(O) press(O)
-- Triangle: a police SUV (model 295) is close, a bike (273) is closer
local TRI=9 CARS_NEAR={50,51} local oldPos=VehicleGetPosXYZ VehicleGetPosXYZ=function(v) if v==51 then return W.x+1,W.y,W.z end return W.x+3,W.y,W.z end W.car=false PedWarpIntoCar=function(p,v) W.car=v L('in car '..v) end
PAD[TRI]=true run(60) PAD[TRI]=nil run(600) assert(W.car==50,'should enter the car, got '..tostring(W.car))
PAD[TRI]=true run(60) PAD[TRI]=nil run(600) assert(not W.car,'should get out')
CARS_NEAR=nil VehicleGetPosXYZ=oldPos print('triangle ok')
-- every page, every entry runs
for i=1,14 do press(O) if W.ctl==1 then break end end
math.randomseed(5) open() for i=1,6000 do if W.ctl==1 then open() end press(math.random(0,9)>7 and O or ({U,D,LF,R,X,X})[math.random(1,6)]) if math.random(1,40)==1 then W.z=W.z+1 end end
run(3000) assert(not MISSING,MISSING) print('random presses ok') for i=1,14 do print(LOG[i]) end print('MEM KB',gcinfo())
