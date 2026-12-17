local ssub, sfind, slen, sgsub = string.sub, string.find, string.len, string.gsub
-- mock game for the Vita menu (real Lua 5.0, float numbers). Run from the repository root:
--   tools/vluac.exe -r test/test.lua
local function readAll(p) local f = assert(io.open(p, 'r')) local t = f:read('*a') f:close() return t end
local MENU_SRC = readAll('menu/menu.lua')
ImportScript = function(f) if f == 'BModFgt.lua' then return assert(loadstring(readAll('menu/combat.lua'), 'combat'))() end assert(f == 'BModStr.lua') assert(loadstring(readAll('menu/data.lua') .. 'BMDATA = {LANDMARKS, CLOTHES}\n' .. readAll('menu/street.lua'), 'street'))() end
T=0 PAD={} LOG={} W={area=0,x=270,y=-110,z=6.4,hp=100,pp=200,mission=false,car=false,wep=-1,owned={},cl={},ctl=1,h=10}
local function L(s) table.insert(LOG,T..' '..s) end
GetTimer=function() return T end
Wait=function(n) coroutine.yield(n) end
SLOTS={}
local function vis() local t={} for i=1,5 do local x=SLOTS[i] if x and x.e>=T then table.insert(t,ssub(x.s,4)) end end if table.getn(t)==0 then return nil end return table.concat(t,'|') end
TextClear=function() SLOTS={} end
CMD={} LAST={}
TextPrintString=function(s,d,st) assert(st==0,'style')
 if ssub(s,1,3)=='BM@' then -- a command for the plugin: numbers must be plain whole numbers
  local op=ssub(s,4,4) LAST[op]=s if op~='P' and op~='T' then table.insert(CMD,ssub(s,4)) end
  if op~='T' then assert(not sfind(s,'[^%d%- ]',5),'bad number in '..s) end return end assert(ssub(s,1,3)=='BM:','marker') assert(slen(s)<=255,'too long '..slen(s))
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
LOADED={} LoadAnimationGroup=function(g) LOADED[g]=(LOADED[g] or 0)+1 end VehicleSetAccelerationMult=function(v,m) L('power '..v..' x'..m) end
VehicleSetPosXYZ=function(v,x,y,z) L('lift '..v) end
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
open() press(D) press(D) press(X) show('weapons')
-- "Give all": everything that can be stored, and an honest count when the game refuses one
do local give=GiveWeaponToPlayer GiveWeaponToPlayer=function(w) if w~=437 then give(w) end end
 press(X) assert(sfind(SCREEN,'Got 13 of 14',1,true),SCREEN) GiveWeaponToPlayer=give
 press(X) assert(sfind(SCREEN,'All 14 storable',1,true),SCREEN) local n=0 for _ in pairs(W.owned) do n=n+1 end
 assert(n==14 and W.owned[325] and W.owned[437] and not W.owned[300]) print('give all ok',n) end
press(D) press(X) run(500) assert(W.wep==303) press(O)
press(D) press(X) for i=1,10 do press(D) end press(X) run(1500) assert(W.car) assert(W.ctl==1)
open() for i=1,4 do press(D) end press(X) for i=1,5 do press(X) press(D) end show('cheats') run(1000)
assert(W.hp==200 and W.pp==0 and W.inv) EHP=40 run(400) assert(EHP==0)
W.am=2 run(1200) assert(W.am==50)
press(U) show('wrap') press(O) press(D) press(X) press(U) press(U) press(X) run(6000) show('clothes') local n=0 for _ in pairs(W.cl) do n=n+1 end print('clothes',n)
press(O) press(D) press(X) press(X) assert(W.h==11) for i=1,5 do press(D) end press(X) assert(W.frz) show('time') press(O) press(O) assert(W.ctl==1)
W.mission=true open() press(X) press(X) press(X) run(200) show('mission block') W.mission=false for i=1,5 do press(O) end assert(W.ctl==1)
-- money multiplier x2, then earning $5
open() for i=1,5 do press(D) end press(X) press(X) assert(SCREEN and sfind(SCREEN,'x2'),SCREEN) press(O) press(O)
run(500) W.money=W.money+500 run(300) assert(W.money==1500,'money '..W.money) print('money ok',W.money)
-- the menu's own gift is not multiplied
local before=W.money open() for i=1,5 do press(D) end press(X) press(D) press(X) run(1500) assert(W.money==before+10000,'gift '..W.money) press(O) press(O)
-- hobo moves
open() for i=1,5 do press(D) end press(X) press(D) press(D) press(D) press(X) assert(DONE['1_06_17'] and DONE['1_06_01'] and not DONE['C_Wrestling_1']) show('unlocks') press(O) press(O)
-- Triangle: a police SUV (model 295) is close, a bike (273) is closer; nobody is in it
-- people and cars have real places here, so the test sees where everybody ends up
W.z0=W.z local TRI,H=9,0.9 local oldPos,oldXYZ,oldHead=VehicleGetPosXYZ,PlayerGetPosXYZ,PedGetHeading
local CAR={x=W.x+3,y=W.y,z=W.z+0.4} local COP={x=0,y=0,z=0} local node={} local alive,grabs=true,true
local function pos(p) if p==0 then return W end assert(p==5,'ped '..tostring(p)) return COP end
VehicleGetPosXYZ=function(v) assert(v==50 or v==51) if v==51 then return W.x+1,W.y,W.z end return CAR.x,CAR.y,CAR.z end
PlayerGetPosXYZ=function() if W.car then return CAR.x,CAR.y,CAR.z end return W.x,W.y,W.z end
PedGetPosXYZ=function(p) if p==0 then return PlayerGetPosXYZ() end return COP.x,COP.y,COP.z end
local driverIn,anim=false,true
PedGetHeading=function(p) if (p==0 and W.car) or (p==5 and driverIn) then return H end return 0 end
PedSetPosXYZ=function(p,x,y,z) assert(type(z)=='number') local q=pos(p) assert(z>W.z0-0.1 and z<W.z0+0.3,'put at height '..z) q.x,q.y,q.z=x,y,W.z0 L('put '..p) end
PedMoveToXYZ=function(p,how,x,y,z) if anim then PedSetPosXYZ(p,x,y,z) end L('walks '..p) end
PedFaceHeading=function(p,d) assert(d>=0 and d<=360) end PedSetGrappleTarget=function() end
PedSetActionNode=function(p,n,f) assert(type(n)=='string' and type(f)=='string') L('node '..p..' '..n) node[p]=n
 if sfind(n,'GrappleAttempt',1,true) and grabs then node[5]='/Global/Actions/Grapples/Front/Grapples/Hold_Idle/RCV' end
 if sfind(n,'PushFwd',1,true) then node[5]='/Global/HitTree/Standing/PostHit/BellyUp/On_Ground' end end
PedIsPlaying=function(p,n) return node[p] and sfind(node[p],n,1,true)==1 end
PedIsValid=function(p) return p==5 and alive or p==0 end
W.car=false CARS_NEAR={50,51} VehicleIsValid=function(v) return v==50 or v==51 end
PedWarpIntoCar=function(p,v) assert(p==0) assert(not driverIn,'warped onto the driver') W.car=v L('warp in '..v) end
PedIsInVehicle=function(p,v) if p==0 then return W.car==v end return driverIn and v==50 end VehicleFromDriver=function(p) return W.car or nil end
local function seat(p) local q=pos(p) q.x,q.y,q.z=CAR.x-math.cos(H)*0.4,CAR.y-math.sin(H)*0.4,CAR.z if p==0 then W.car=false else driverIn=false end end
PedWarpOutOfCar=function(p) L('warp out '..p) seat(p) end -- as in the game: he stays where the seat is
PedEnterVehicle=function(p,v) assert(not driverIn,'got in on top of the driver') if anim then W.car=v end L('walk in '..v) end
PedExitVehicle=function(p) L('walk out '..p) if anim then seat(p) end end
PedClearObjectives=function(p) assert(p==0) L('clear') end PedIsInAnyVehicle=function(p) return p==5 and driverIn end
VehicleStop=function(v) assert(v==50) end VehicleEnableEngine=function(v,on) L('engine '..tostring(on)) end
PedAttackPlayer=function(p) L('attacks '..p) end PedFlee=function(p) L('flees '..p) end
TARGET=-1 PedGetTargetPed=function() return TARGET end FIGHT=false PedIsInCombat=function() return FIGHT end
local function tap(hold) LOG={} CMD={} node={} PAD[TRI]=true run(hold or 60) PAD[TRI]=nil run(9000) return table.concat(LOG,' | ')..' || '..table.concat(CMD,' | ') end
local function has(s,...) for i=1,arg.n do assert(sfind(s,arg[i],1,true),'no "'..arg[i]..'" in: '..s) end end
-- on the ground at the driver's side, outside the car's body
local function beside(p,what) local q=pos(p) local dx,dy=q.x-CAR.x,q.y-CAR.y local side=dx*math.cos(H)+dy*math.sin(H) local along=dy*math.cos(H)-dx*math.sin(H)
 assert(side<-1.6 and side>-2.6 and math.abs(along)<1,what..': side '..side..' along '..along) assert(math.abs(q.z-6.4)<0.3 or math.abs(q.z-W.z0)<0.3,what..' height '..q.z) end
local r=tap() assert(W.car==50) has(r,'walk in 50','D 50 2 100','D 50 2 0','X 50') assert(not sfind(r,'warp'))
r=tap() assert(not W.car) has(r,'walk out 0') beside(0,'out')
-- a cop is driving: he is pulled out, held, pushed over, and comes after Jimmy
W.pp=0 driverIn=true r=tap() assert(W.car==50 and not driverIn) has(r,'walks 0','warp out 5','GrappleAttempt','PushFwd','node 0 /Global/Player','walk in 50','attacks 5','engine false','engine true','D 50 2 100') assert(W.pp==0,'never wanted is on')
beside(5,'cop') assert(W.ctl==1 and not sfind(r,'BounceLegs',1,true)) tap()
-- the grab does not work (no room, for example): he goes down all the same
grabs=false driverIn=true r=tap() assert(W.car==50) has(r,'GrappleAttempt','node 5 /Global/HitTree/Standing/PostHit/BellyUp/OnGroundBounce') assert(not sfind(r,'PushFwd',1,true) and W.ctl==1) tap() grabs=true
-- an ordinary driver runs, or now and then hits back
local oldModel=VehicleGetModelId VehicleGetModelId=function(v) return ({[50]=286,[51]=273})[v] end
local ran,fought=0,0 for i=1,24 do driverIn=true r=tap() assert(W.car==50 and W.ctl==1) if sfind(r,'flees 5',1,true) then ran=ran+1 else has(r,'attacks 5') fought=fought+1 end tap() assert(not W.car) beside(0,'out again') end
print('drivers: ran',ran,'fought',fought) assert(ran>fought and fought>0)
-- the driver vanishes just then
alive=true driverIn=true local wo=PedWarpOutOfCar PedWarpOutOfCar=function(p) wo(p) if p==5 then alive=false end end r=tap() assert(W.car==50 and W.ctl==1) PedWarpOutOfCar=wo alive=true tap()
-- nobody reacts to the game's own commands: everyone is moved by hand, twice with waiting, then at once
anim=false driverIn=true r=tap() assert(W.car==50) has(r,'warp out 5','clear','warp in 50') beside(5,'by hand') r=tap() assert(not W.car) has(r,'warp out 0','put 0') beside(0,'out by hand')
tap() tap() r=tap() assert(W.car==50 and not sfind(r,'walk in'),r) tap() assert(not W.car) beside(0,'out at once') anim=true
-- holding Triangle only works the door
r=tap(900) assert(not W.car) has(r,'O 50')
-- someone right in front of Jimmy: leave Triangle to the game
COP.x,COP.y,COP.z=W.x+1,W.y,W.z TARGET=5 r=tap() assert(not W.car and not sfind(r,'warp')) TARGET=-1
-- not during missions, and not with no car about
W.mission=true tap() assert(not W.car) W.mission=false CARS_NEAR=nil tap() assert(not W.car) CARS_NEAR={50,51}
-- pulled out of a parked car by somebody who is fighting Jimmy; not by a bystander, not in a mission, not while driving
local function wait(ms) LOG={} node={} run(ms) return table.concat(LOG,' | ') end
local function near() COP.x,COP.y,COP.z=CAR.x-3,CAR.y,W.z0 end
PedFindInAreaXYZ=function() return true,0,5 end run(50000) near() W.car=50 TARGET=0
assert(not sfind(wait(15000),'warp out',1,true),'bystander') FIGHT=true W.mission=true assert(not sfind(wait(5000),'warp out',1,true),'mission') W.mission=false
local px=CAR.x for i=1,40 do CAR.x=CAR.x+1 near() assert(not sfind(wait(330),'warp out',1,true),'driving') end
r=wait(6000) has(r,'walks 5','warp out 0','Shove','node 0 /Global/HitTree/Standing/PostHit/BellyUp/OnGroundBounce','attacks 5') assert(not W.car and W.ctl==1) beside(0,'dragged out') beside(5,'attacker')
-- driving off in time
run(12000) near() W.car=50 anim=false for i=1,60 do run(100) if sfind(table.concat(LOG,'|'),'walks 5',1,true) and i>1 then break end end LOG={} CAR.x=CAR.x+6 r=wait(3000) assert(W.car==50 and W.ctl==1 and not sfind(r,'warp out',1,true)) anim=true
-- switched off in the menu
W.car=false FIGHT=false TARGET=-1 CAR.x=px print('triangle ok')
-- fighting styles: Brawler from the start; taps make a combo, holding is the heavy move, all only next to an opponent
do local SQ=6 local drawn,oldTarget,oldMe,oldPos2=PedIsPlaying,PedGetTargetPed,PedGetWeapon,PlayerGetPosXYZ
 local nodes,act={},{} local downP,busyT,theirs,hurtN,hurt,refuse,reactT=false,0,{},0,0,0,0 local cur=''
 assert(LOADED.Russell==1 and LOADED.G_Striker==1 and not LOADED.Nemesis,'Brawler is loaded at the start')
 PedSetActionNode=function(p,n,f) if p==0 then if refuse>0 then refuse=refuse-1 return end table.insert(nodes,n) act[n]=f cur=n busyT=T+400 else table.insert(theirs,n) reactT=T+900 end end
 PedIsPlaying=function(p,n) if p==0 then return T<busyT and sfind(cur,n..'/',1,true)==1 end if SOFT and p==5 and n=='/Global/HitTree' and T>busyT-260 and T<busyT-180 then return true end
  return p==5 and (downP and sfind(n,'BellyUp',1,true)~=nil or n=='/Global/HitTree' and T<reactT or BLOCK and sfind(n,'BlockHits',1,true)~=nil) end
 PedApplyDamage=function(p,n) assert(p==5) hurtN,hurt=hurtN+1,hurt+n end PedFaceObjectNow=function() end SPARKS=0 EffectCreate=function() SPARKS=SPARKS+1 end
 PlayerSetPosSimple=function(x,y,z) W.x,W.y,W.z=x,y,z end
 local STK={0,0} local oldStick=GetStickValue GetStickValue=function(b,p) if b==16 then return STK[1] elseif b==17 then return STK[2] end return oldStick(b,p) end
 PedGetWeapon=function() return -1 end PedGetTargetPed=function() return 5 end
 W.car=false W.mission=false COP.x,COP.y,COP.z=W.x+1,W.y,W.z
 local function square(ms) PAD[SQ]=true run(ms) PAD[SQ]=nil run(60) end
 local function got(what,n) assert(nodes[n or 1] and sfind(nodes[n or 1],what,1,true),what..' / '..tostring(nodes[n or 1])) end
 local function reset() nodes={} run(3000) nodes={} end
 local function combos(k) open() for i=1,7 do press(D) end press(X) press(X) assert(sfind(SCREEN,'COMBOS',1,true),SCREEN) for i=1,k do press(D) end press(X) local s=SCREEN for i=1,3 do press(O) end return s end
 assert(sfind(combos(1),'Combo system: OFF',1,true))
 reset() for i=1,5 do square(60) run(800) end
 assert(table.getn(nodes)==5,'taps '..table.getn(nodes)) got('/Global/G_Melee_A/Offense/Short/Strikes/LightAttacks/RightHook') got('OverHand',2) got('HeavyKnee',3) got('RightHook',4) got('OverHand',5)
 assert(act[nodes[1]]=='Act/Anim/G_Melee_A.act')
 reset() for i=1,12 do square(34) end run(1500) assert(table.getn(nodes)<=5,'moves cut each other off: '..table.getn(nodes))
 reset() square(700) run(900) assert(table.getn(nodes)==1) got('KickThrust')
 downP=true reset() square(60) run(900) got('GroundPunch') downP=false
 COP.x=W.x+6 reset() square(60) run(900) got('RightHook') COP.x=W.x+1
 PedGetWeapon=function() return 303 end reset() square(60) run(900) assert(not nodes[1],'weapon in hand') PedGetWeapon=function() return -1 end
 -- missions: styles work, except in the lessons that wait for certain moves, and when switched off
 local LESSON MissionActiveSpecific=function(m) return LESSON==m end
 W.mission=true reset() square(60) run(900) got('RightHook')
 for _,m in ipairs({'1_02','1_06_01','1_06_17','C_Wrestling_3'}) do LESSON=m reset() square(60) run(900) assert(not nodes[1],'lesson '..m) end LESSON=nil
 open() for i=1,7 do press(D) end press(X) press(U) press(X) assert(sfind(SCREEN,'In missions too: OFF',1,true),SCREEN) press(O) press(O)
 reset() square(60) run(900) assert(not nodes[1],'switched off in missions')
 open() for i=1,7 do press(D) end press(X) press(U) press(X) press(O) press(O) reset() square(60) run(900) got('RightHook') W.mission=false
 W.car=50 reset() square(60) run(900) assert(not nodes[1],'in a car') W.car=false
 PedGetTargetPed=function() return -1 end reset() square(60) run(900) got('RightHook') PedGetTargetPed=function() return 5 end
 -- every style can be chosen and all of its moves come out; the last entry gives Jimmy his own punches back
 for s=2,13 do open() for i=1,7 do press(D) end press(X) assert(sfind(SCREEN,'FIGHTING STYLE',1,true),SCREEN) for i=1,s do press(D) end press(X) run(600) assert(sfind(SCREEN,'ON',1,true)) press(O) press(O)
  reset() for i=1,4 do square(60) run(1000) end square(700) run(1200)
  if s<13 then assert(table.getn(nodes)==5,'style '..s..': '..table.getn(nodes)) if s==2 then got('/Global/BoxingPlayer/EvadeBank/')
    -- locked on he stands further away: he steps in, and the combo goes on
    local home=W.x COP.x=W.x+2.4 reset() for i=1,3 do square(60) run(500) end assert(table.getn(nodes)==3,'locked on: '..table.getn(nodes)) got('LeftCharge') got('RightCharge',2) got('Right2',3) assert(COP.x-W.x<1.3 and COP.x-W.x>1,'steps in: '..(COP.x-W.x))
    -- the game's own punch pushes the move aside once: it comes out all the same
    reset() refuse=1 square(60) run(900) assert(table.getn(nodes)==1) got('LeftCharge') refuse=0 W.x=home COP.x=W.x+1 end
   if s==8 then
    EHP=50 local function flick(wait,ms,y) reset() theirs,hurtN,hurt,SPARKS={},0,0,0 STK={0,y or 1} run(wait) PAD[SQ]=true run(ms) STK={0,0} PAD[SQ]=nil end
    local function theirsIs(what,n) assert(theirs[n or 1] and sfind(theirs[n or 1],what,1,true),what..' / '..tostring(theirs[n or 1])) end
    flick(200,60) run(600) got('P_Striker_A') theirsIs('Front_Float') assert(hurt==9 and SPARKS==0,'wind god fist '..hurt)
    square(60) run(420) square(60) run(420) square(60) run(900) assert(table.getn(nodes)==4,'juggle '..table.getn(nodes)) got('LeftCharge',2) got('RightCharge',3) got('JackieKick',4) theirsIs('Front_Float',3) theirsIs('KNOCKDOWN',4)
    flick(34,60) run(600) got('P_Striker_A') assert(hurt==13 and SPARKS==2,'electric '..hurt)
    BLOCK=true flick(200,60) run(600) assert(hurt==0 and not theirs[1],'blocked') flick(34,60) run(600) assert(hurt==13,'electric goes through a guard') BLOCK=nil
    flick(100,500) run(1500) got('MidKick') got('Right2',2) theirsIs('LEG_') theirsIs('KNOCKDOWN',2)
    flick(700,60,-1) run(900) got('MidKick') assert(not nodes[2]) flick(700,600,-1) run(900) got('UpperCut') theirsIs('Front_Float')
    flick(700,600) run(900) got('KickThrust') reset() theirs={} square(600) run(900) got('Right4') theirsIs('BODYSTUN')
    flick(700,60) run(900) got('LeftCharge') -- running at somebody is not a crouch dash
    W.mission=true flick(200,60) run(600) assert(hurt==9 and not theirs[1],'missions: nobody is thrown around') W.mission=false
   end else assert(not nodes[1],'original') end end
 assert(LOADED.Nemesis==1,'groups are loaded once')
 -- the combo system: taps and holds in a row, counted on the screen
 local function style(n) open() for i=1,7 do press(D) end press(X) for i=1,n do press(D) end press(X) run(700) press(O) press(O) end
 style(1) assert(sfind(combos(1),'Combo system: ON',1,true)) EHP=50 SOFT=true
 reset() theirs={} square(60) run(300) square(600) run(500) got('RightHook') got('UpperCut',2) theirsIs=nil assert(sfind(theirs[1],'Front_Float',1,true)) 
 assert(SCREEN and sfind(SCREEN,'hits',1,true),'counter '..tostring(SCREEN)) run(3500) assert(not SCREEN)
 reset() square(60) run(300) square(60) run(300) square(600) run(900) got('KickThrust',3) 
 -- the auto combo, by taps and by itself
 assert(sfind(combos(2),'Auto combo: Tap',1,true)) reset() for i=1,6 do square(60) run(420) end assert(table.getn(nodes)==6,'auto tap '..table.getn(nodes)) got('UpperCut',3)
 assert(sfind(combos(2),'Auto combo: Full',1,true)) reset() square(60) run(5000) assert(table.getn(nodes)==6,'auto full '..table.getn(nodes)) got('KickThrust',6)
 assert(sfind(combos(2),'Auto combo: Off',1,true))
 -- Jimmy's own punch is stopped as soon as it starts
 reset() cur='/Global/Player/Attacks/Strikes/LightAttacks/Left1' busyT=T+400 run(100) got('/Global/Player') assert(not sfind(cur,'Strikes',1,true))
 cur='/Global/Player/Attacks/Grapples/GrappleAttempt' busyT=T+400 nodes={} run(100) assert(not nodes[1],'his grabs stay')
 -- the guide: every style, every combo, every line short enough; and Jimmy shows one
 for s=1,13 do style(s) open() for i=1,7 do press(D) end press(X) press(X) press(X) assert(sfind(SCREEN,'COMBO GUIDE',1,true),SCREEN)
  local list=COMBAT.list(COMBAT.STYLES[s]) for k=1,table.getn(list) do assert(sfind(SCREEN,list[k][1],1,true),SCREEN) press(X) assert(sfind(SCREEN,'Show me',1,true),SCREEN)
   sgsub(SCREEN,'[^|]+',function(l) assert(slen(l)<=66,slen(l)..' '..l) end) press(O) sgsub(SCREEN,'[^|]+',function(l) assert(slen(l)<=66,slen(l)..' '..l) end) press(D) end
  for i=1,4 do press(O) end end
 style(1) reset() open() for i=1,7 do press(D) end press(X) press(X) press(X) for i=1,3 do press(D) end press(X) press(X) assert(W.ctl==1) run(4000)
 assert(table.getn(nodes)==5,'shown '..table.getn(nodes)) got('UpperCut',2) print('combos ok') GetStickValue=oldStick
 local ld=AreaIsLoading AreaIsLoading=function() return true end run(5000) AreaIsLoading=ld open() for i=1,7 do press(D) end press(X) press(D) press(X) press(O) press(O) run(500)
 AreaIsLoading=function() return true end LOADED={} run(5000) AreaIsLoading=ld run(1000) assert(LOADED.Russell==1 and LOADED.G_Striker==1,'animations come back after loading')
 PedIsPlaying,PedGetTargetPed,PedGetWeapon=drawn,oldTarget,oldMe print('styles ok')
 -- the closet: its marker comes from the game; a hint once on arrival, and D-pad Down opens the styles right there
 local function opens() PAD[D]=true run(900) PAD[D]=nil run(100) local s=SCREEN for i=1,4 do press(O) if W.ctl==1 then break end end run(3500) assert(W.ctl==1) return s end
 W.area=14 assert(sfind(opens(),'BULLY MODERN',1,true),'no such point in this room') -- POINTLIST is not even there
 local cx,cy,cz=W.x+5,W.y,W.z POINTLIST={_CM_CORONA=77} GetPointList=function(p) assert(p==77) return cx,cy,cz,0,0,0 end
 run(1000) assert(not SCREEN,SCREEN) assert(sfind(opens(),'BULLY MODERN',1,true),'far from the closet')
 cx=W.x+1 run(1000) assert(SCREEN and sfind(SCREEN,'fighting style',1,true),'hint') run(4000) assert(not SCREEN,'hint only once')
 PAD[D]=true run(900) PAD[D]=nil run(100) assert(sfind(SCREEN,'FIGHTING STYLE',1,true)) press(D) press(D) press(X) run(300) assert(sfind(SCREEN,'Boxer (Derby): ON',1,true),SCREEN) press(O) assert(W.ctl==1,'Circle closes it') run(3500)
 cz=W.z+8 run(1000) assert(sfind(opens(),'BULLY MODERN',1,true),'another floor') cz=W.z
 W.area=0 run(1000) assert(sfind(opens(),'BULLY MODERN',1,true),'outdoors') GetPointList=function() return nil end print('closet ok') end
-- getting out brakes first and leaves the engine off; car power follows the car and goes back to normal
do W.car=false CARS_NEAR={50} driverIn=false TARGET=-1 FIGHT=false COP.x=W.x+40 near=nil
 VehicleGetModelId=function(v) return ({[50]=286,[51]=273})[v] end
 CAR.x,CAR.y=W.x+3,W.y tap() assert(W.car==50)
 open() for i=1,3 do press(D) end press(X) for i=1,8 do press(D) end LOG={} press(X) run(1200) has(table.concat(LOG,' | '),'power 50 x1.5') press(D) press(X) run(100) has(table.concat(LOG,' | '),'lift 50') press(O) press(O)
 r=tap() assert(not W.car) has(r,'power 50 x1','engine false') print('car extras ok')
 -- "Drive nearest vehicle" with somebody in it: he gets out first (PedWarpIntoCar above checks the seat is free)
 -- and never the car Jimmy already sits in
 tap() assert(W.car==50) PlayerIsInVehicle=function(v) return W.car==v end open() for i=1,3 do press(D) end press(X) for i=1,3 do press(D) end press(X) assert(sfind(SCREEN,'No vehicle nearby',1,true),SCREEN) press(O) press(O) tap() assert(not W.car)
 driverIn=true open() for i=1,3 do press(D) end press(X) for i=1,3 do press(D) end LOG={} press(X) run(2000) has(table.concat(LOG,' | '),'warp out 5','flees 5','warp in 50') assert(W.car==50) tap() assert(not W.car) end
VehicleGetPosXYZ,PlayerGetPosXYZ,PedGetHeading=oldPos,oldXYZ,oldHead VehicleGetModelId=oldModel CARS_NEAR=nil
-- HUD and map
W.area=0 W.h=0 W.money=5 run(400) W.money=12305 -- (the x2 multiplier from above is still on)
run(400) assert(W.money==24605)
LAST.P,LAST.T=nil,nil run(3000) assert(not LAST.P and not LAST.T,'something sent with nothing to show')
open() press(D) press(X) press(U) press(X) press(U) press(X) press(O) press(O) run(600) -- both switched on
print(LAST.T,LAST.P) assert(LAST.T=='BM@T 12:00 AM  $246.05',LAST.T)
assert(LAST.P=='BM@P '..math.floor(W.x*10+.5)..' '..math.floor(W.y*10+.5)..' 0 1000 85',LAST.P)
W.area=14 run(400) has(LAST.P,' 0 1000 0') W.area=0
open() press(D) press(X) press(U) press(X) press(U) press(X) press(O) press(O) run(600) LAST.P=nil run(600) assert(not LAST.P) -- both off again
CMD={} open() press(D) press(X) press(X) press(X) press(O) press(O) press(O) run(700) print(CMD[1],LAST.T,LAST.P) has(CMD[1],'G ') has(LAST.T,'m') has(LAST.P,' 85') -- the map comes up with the waypoint
local _,_,gx,gy=sfind(CMD[1],'G (%-?%d+) (%-?%d+)') CMD={} W.x,W.y=tonumber(gx)/10,tonumber(gy)/10 run(700) assert(CMD[1]=='G','no arrival') assert(sfind(SCREEN,'arrived'))
open() press(D) press(X) press(U) press(U) press(X) press(O) press(O) CMD={} run(41000) local pts=0 for _,c in ipairs(CMD) do if ssub(c,1,2)=='L ' then local _,k=sgsub(c,'%d+','') pts=pts+k/2 end end print('landmarks sent',pts) assert(pts>20 and pts<=192)
print('map ok')
-- every page, every entry runs
for i=1,14 do press(O) if W.ctl==1 then break end end
math.randomseed(5) open() for i=1,6000 do if W.ctl==1 then open() end press(math.random(0,9)>7 and O or ({U,D,LF,R,X,X})[math.random(1,6)]) if math.random(1,40)==1 then W.z=W.z+1 end end
run(3000) assert(not MISSING,MISSING) print('random presses ok') for i=1,14 do print(LOG[i]) end print('MEM KB',gcinfo())
