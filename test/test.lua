local ssub, sfind, slen, sgsub = string.sub, string.find, string.len, string.gsub
-- mock game for the Vita menu (real Lua 5.0, float numbers). Run from the repository root:
--   tools/vluac.exe -r test/test.lua
local function readAll(p) local f = assert(io.open(p, 'r')) local t = f:read('*a') f:close() return t end
local MENU_SRC = readAll('menu/imported.lua') .. readAll('menu/menu.lua') do local a,b=string.find(MENU_SRC,'--@foe.lua\n',1,true) MENU_SRC=string.sub(MENU_SRC,1,a-1)..'do '..readAll('menu/foe.lua')..' end\n'..string.sub(MENU_SRC,b+1) end
local function part(name, src) return assert(loadstring(src, name))() end
ImportScript = function(f) -- the same parts as in tools/build.py
 if f == 'BModFgt.lua' then part('combat', readAll('menu/combat.lua'))
 elseif f == 'BModStr.lua' then part('street', readAll('menu/data.lua') .. 'BMDATA = {LANDMARKS, CLOTHES}\n' .. readAll('menu/street.lua')) part('race', readAll('menu/race.lua')) part('ninja', readAll('menu/ninja.lua'))
 elseif f == 'BModUi.lua' then for _, n in ipairs({'ui', 'text', 'lock', 'fight', 'maker'}) do part(n, readAll('menu/' .. n .. '.lua')) end
 elseif f == 'BModMor.lua' then part('more', readAll('menu/more.lua')) elseif f == 'BModCar.lua' then for _, n in ipairs({'garage', 'extra', 'tekken', 'hud', 'wheel'}) do part(n, readAll('menu/' .. n .. '.lua')) end elseif f == 'BModPho.lua' then for _, n in ipairs({'fpv', 'phone', 'level', 'together', 'options'}) do part(n, readAll('menu/' .. n .. '.lua')) end else error(f) end end
T=0 PAD={} LOG={} W={area=0,x=270,y=-110,z=6.4,hp=100,pp=200,mission=false,car=false,wep=-1,owned={},cl={},ctl=1,h=10}
local function L(s) table.insert(LOG,T..' '..s) end
GetTimer=function() return T end
Wait=function(n) coroutine.yield(n) end
-- what the plugin would show, from the commands it gets (overlay/ui.h)
M={row={},side={}} NOTES={} KEPT={[102]='1',[160]='1',[161]='-4',[162]='0',[163]='2',[164]='-9',[165]='0',[166]='4',[167]='-1',[168]='0'} -- today's challenges are done: their prizes would upset the sums below
 FIGHTS={} CMD={} LAST={}
local function cells(s) local o={} sgsub(s..'|','([^|]*)|',function(x) table.insert(o,x) end) return o end
local function vis() local o={}
 if M.shown then local p=M.shown table.insert(o,p.title) for i,r in ipairs(p.row) do local v=r.v if r.k=='1' then v='ON' elseif r.k=='0' then v='OFF' end table.insert(o,(i==p.cur+1 and '> ' or '  ')..r.l..(v~='' and ': '..v or '')) end end
 for _,n in ipairs(NOTES) do if T-n.t<2500 then table.insert(o,n.s) end end
 if not o[1] then return nil end return table.concat(o,'|') end
TextClear=function() error('would wipe the texts of the game') end
TextPrintString=function(s,d,st) assert(st==0,'style') assert(slen(s)<255,'too long '..slen(s)) assert(ssub(s,1,3)=='BM@','marker')
 local op,rest=ssub(s,4,4),ssub(s,5) LAST[op]=s
 if op=='M' then local k=ssub(rest,1,1) rest=ssub(rest,2)
  if k=='B' then local c=cells(rest) local _,_,a,b,f,n,dp=sfind(c[1],'^ (%d+) (%d+) (%d+) (%d+) ([01])$') assert(a,'page '..rest) M={shown=M.shown,deep=dp+0,tab=a+0,cur=b+0,first=f+0,all=n+0,title=c[2],row={},side={}} assert(table.getn(c)==4) assert(M.cur<12)
  elseif k=='R' then local c=cells(ssub(rest,2)) assert(table.getn(c)==2,rest) assert(slen(c[1])<72 and slen(c[2])<40,'cut off: '..rest) table.insert(M.row,{k=ssub(rest,1,1),l=c[1],v=c[2]}) assert(table.getn(M.row)<=12)
  elseif k=='D' then assert(slen(rest)<240 and not sfind(rest,'|',1,true),rest) M.desc=rest
  elseif k=='S' then local c=cells(rest) assert(sfind(c[1],'^ %-?%d+$') and table.getn(c)==3,rest) assert(slen(c[2])<48 and slen(c[3])<40,rest) table.insert(M.side,c)
  elseif k=='E' then assert(M.row[M.cur+1],'nothing selected in '..M.title) local x=M M={row={},side={},shown=x}
  elseif k=='H' then local _,_,a,b,c=sfind(rest,'^ (%d) (%d) (%d+)$') assert(a,'H '..rest) M.hand,M.wall,M.who=a+0,b+0,c+0 M.talk={}
  elseif k=='F' then local _,_,a,b,c=sfind(rest,'^ (%d+) (%d+)|([^|]*)$') assert(a,'F '..rest) local w=M.row[table.getn(M.row)] w.who,w.badge,w.sub=a+0,b+0,c
  elseif k=='L' then local _,_,a,c=sfind(rest,'^ ?(%d+)|([^|]*)$') assert(a and slen(c)<124,'L '..rest) table.insert(M.talk,{a+0,c}) assert(table.getn(M.talk)<=8)
  elseif k=='X' then M.shown=nil elseif k=='K' then assert(M.shown) elseif k=='T' then assert(table.getn(cells(rest))==(UI.TABS==PHONE.TABS and 8 or UI.TABS==PHONE.HOME and 1 or 7)) elseif k=='C' then assert(sfind(rest,'^ %d+ %d+ %d+$')) else error('M'..k) end return end
 if op=='N' then local c=cells(rest) assert(table.getn(c)==3 and slen(c[1])==1,rest) assert(slen(c[2])<64 and slen(c[3])<120,rest) table.insert(NOTES,{t=T,s=c[2]..(c[3]~='' and ': '..c[3] or '')}) return end
 if op=='A' then assert(PHONEV,'an old plugin gets no calls this way') local _,_,a,b,c,d,n,l=sfind(rest,'^ ([1-4]) ([0-3]) (%d+) (%d+)|([^|]*)|([^|]*)$') assert(a or rest==' 0','A '..rest) if a then assert(slen(n)<32 and slen(l)<120) CALL={t=T,p=a+0,wall=b+0,who=c+0,name=n,line=l} else CALL=nil end return end
 if op=='K' then local _,_,a,b=sfind(rest,'^ (%d+) (%-?%d+)$') assert(a,'keep '..rest) assert(a+0<1024) KEPT[a+0]=b return end
 if op=='W' or op=='J' or op=='V' then assert(HUDV and HUDV~='-','an old plugin gets none of it') FIGHTS[op]={t=T,s=rest} return end
 if op=='C' or op=='I' or op=='Y' or op=='F' or op=='Z' then FIGHTS[op]={t=T,s=rest} assert(op=='I' or op=='Y' or op=='F' or sfind(rest,'^ %d+ %d+ %d+'),s) if op=='I' then assert(slen(rest)<205,slen(rest)..rest) end return end
 if op~='P' and op~='T' then table.insert(CMD,ssub(s,4)) end
 if op~='T' then assert(not sfind(s,'[^%d%- ]',5),'bad number in '..s) end end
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
	format = function(f, ...) if ssub(f,1,3)=="BM?" then if NOPLUGIN then return f end if f=="BM?h" then return HUDV or "-" end if f=="BM?p" then return PHONEV or "-" end return KEPT[arg[1]] or "-" end local o = "" for i = 1, arg.n do assert(type(arg[i]) == "number", "format only takes numbers") o = o .. rformat(f, arg[i]) end return o end,
}
assert(loadstring(MENU_SRC, 'menu'))()
local co=coroutine.create(main)
local function run(ms) local e=T+ms while T<e do local ok,w=coroutine.resume(co) if not ok then error('THREAD DIED: '..tostring(w)) end T=T+math.max(33,w or 0) end
 SCREEN=vis() if SCREEN and sfind(SCREEN,'error') then error(SCREEN) end end
local function press(b) PAD[b]=true run(40) PAD[b]=nil run(70) assert(not MISSING,MISSING) end
local U,D,LF,R,X,O=2,3,0,1,7,8
local function show(t) print('--- '..t) print(sgsub(SCREEN or '(nothing)','|','\n')) end
local function open() PAD[D]=true run(900) PAD[D]=nil run(100) end
local TABS={PHONE=1,CARS=2,FIGHT=3,JIMMY=4,WORLD=5,CHEATS=6,SETTINGS=7}
local function shut() for i=1,9 do if not UI.open then return end press(O) end error('menu stays open') end
local function at(l) for i=1,60 do local p=M.shown assert(p,'menu closed, looking for '..l) if ssub(p.row[p.cur+1].l,1,slen(l))==l then return p.row[p.cur+1] end press(D) end error('no entry "'..l..'" in '..tostring(SCREEN)) end
local APP={MAP='Map',FRIENDS='Contacts',JOBS='Jobs',GARAGE='Garage',CAMERA='Camera',ME='Jimmy'}
local function go(tab,...) if APP[tab] then if UI.open then shut() end open() for i=1,9 do if M.shown.tab==0 then break end press(12) end at(APP[tab]) press(X) assert(UI.open and UI.TABS==PHONE.TABS,tab) for i=1,arg.n do at(arg[i]) press(X) end return end if UI.open then shut() end open() assert(UI.open,'not open') for i=1,9 do if M.shown.tab==TABS[tab]-1 then break end press(12) end assert(M.shown.tab==TABS[tab]-1) for i=1,arg.n do at(arg[i]) press(X) end end
local function val(l) local r=at(l) if r.k=='1' then return 'ON' elseif r.k=='0' then return 'OFF' end return r.v end
run(3500) assert(not SCREEN) for i=1,60 do W.x=W.x+0.1 run(33) end show('boot') assert(SCREEN and sfind(SCREEN,'D%-pad')) assert(UI.loaded) run(3000) W.x=270
PAD[D]=true run(300) PAD[D]=nil run(100) assert(W.ctl==1,'short press opened it')
open() assert(SCREEN and sfind(SCREEN,'>')) assert(W.ctl==0) show('open') shut()
go('MAP','Fast travel','Bullworth Academy',"Boys' Dorm") run(1500) assert(W.ctl==1) assert(math.abs(W.x-271.2)<.01)
go('JIMMY','Weapons') show('weapons')
-- "Give all": everything that can be stored, and an honest count when the game refuses one
do local give=GiveWeaponToPlayer GiveWeaponToPlayer=function(w) if w~=437 then give(w) end end
 press(X) assert(sfind(SCREEN,'Got 13 of 14',1,true),SCREEN) GiveWeaponToPlayer=give
 press(X) assert(sfind(SCREEN,'All 14 storable',1,true),SCREEN) local n=0 for _ in pairs(W.owned) do n=n+1 end
 assert(n==14 and W.owned[325] and W.owned[437] and not W.owned[300]) print('give all ok',n) end
press(D) press(X) run(500) assert(W.wep==303) shut()
go('CARS','Spawn a vehicle','Taxi') run(1500) assert(W.car) assert(W.ctl==1)
go('CHEATS','Unlimited health','Never wanted','Unlimited ammo','1-hit KO','Super jump') show('cheats') run(1000)
assert(W.hp==200 and W.pp==0 and W.inv) EHP=40 run(400) assert(EHP==0)
W.am=2 run(1200) assert(W.am==50)
go('JIMMY','Unlocks and clothes','Unlock all clothes') run(6000) show('clothes') local n=0 for _ in pairs(W.cl) do n=n+1 end print('clothes',n)
go('WORLD','Skip 1 hour') assert(W.h==11) go('WORLD','Freeze clock') assert(W.frz) show('time') shut() assert(W.ctl==1)
W.mission=true go('MAP','Fast travel','Bullworth Academy','Library') run(200) assert(sfind(SCREEN,'Not during missions',1,true)) W.mission=false shut() assert(W.ctl==1)
-- money multiplier x2, then earning $5
go('JIMMY','Money multiplier') assert(val('Money multiplier')=='200%') shut()
run(500) W.money=W.money+500 run(300) assert(W.money==1500,'money '..W.money) print('money ok',W.money)
-- the menu's own gift is not multiplied
local before=W.money go('JIMMY','Unlocks and clothes','Give $100') run(1500) assert(W.money==before+10000,'gift '..W.money) shut()
-- hobo moves
go('JIMMY','Unlocks and clothes','Hobo fighting moves') assert(DONE['1_06_17'] and DONE['1_06_01'] and not DONE['C_Wrestling_1']) show('unlocks') shut()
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
TARGET=-1 PedGetTargetPed=function() return TARGET end FIGHTING=false PedIsInCombat=function() return FIGHTING end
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
assert(not sfind(wait(15000),'warp out',1,true),'bystander') FIGHTING=true W.mission=true assert(not sfind(wait(5000),'warp out',1,true),'mission') W.mission=false
local px=CAR.x for i=1,40 do CAR.x=CAR.x+1 near() assert(not sfind(wait(330),'warp out',1,true),'driving') end
r=wait(6000) has(r,'walks 5','warp out 0','Shove','node 0 /Global/HitTree/Standing/PostHit/BellyUp/OnGroundBounce','attacks 5') assert(not W.car and W.ctl==1) beside(0,'dragged out') beside(5,'attacker')
-- driving off in time
run(12000) near() W.car=50 anim=false for i=1,60 do run(100) if sfind(table.concat(LOG,'|'),'walks 5',1,true) and i>1 then break end end LOG={} CAR.x=CAR.x+6 r=wait(3000) assert(W.car==50 and W.ctl==1 and not sfind(r,'warp out',1,true)) anim=true
-- switched off in the menu
W.car=false FIGHTING=false TARGET=-1 CAR.x=px print('triangle ok')
-- fighting styles: Brawler from the start; taps make a combo, holding is the heavy move, all only next to an opponent
do local SQ=6 local drawn,oldTarget,oldMe,oldPos2=PedIsPlaying,PedGetTargetPed,PedGetWeapon,PlayerGetPosXYZ
 local nodes,act={},{} local downP,busyT,theirs,hurtN,hurt,refuse,reactT=false,0,{},0,0,0,0 local cur=''
 assert(LOADED.Russell==1 and LOADED.G_Striker==1,'Brawler is loaded at the start')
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
 BM.S.knock=false -- these count on the opponent staying where he is
 local function reset() nodes={} run(3000) nodes={} end
 local function flip(l) go('FIGHT') local r=at(l) press(X) local v=val(l) shut() return v end
 local function style(n) go('FIGHT') at('Fighting style') press(X) for i=1,20 do if M.shown.first+M.shown.cur==n then break end press(D) end press(X) run(700) shut() assert(FIGHT.style()==COMBAT.STYLES[n]) end
 assert(flip('Combo system')=='OFF')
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
 assert(flip('Styles in missions too')=='OFF')
 reset() square(60) run(900) assert(not nodes[1],'switched off in missions')
 flip('Styles in missions too') reset() square(60) run(900) got('RightHook') W.mission=false
 W.car=50 reset() square(60) run(900) assert(not nodes[1],'in a car') W.car=false
 PedGetTargetPed=function() return -1 end reset() square(60) run(900) got('RightHook') PedGetTargetPed=function() return 5 end
 -- every style can be chosen and all of its moves come out; the last entry gives Jimmy his own punches back
 local NS=table.getn(COMBAT.STYLES) for s=2,NS do style(s)
  reset() for i=1,4 do square(60) run(1000) end square(700) run(1200)
  if COMBAT.STYLES[s].light then assert(table.getn(nodes)==5,'style '..s..': '..table.getn(nodes)) if s==2 then got('/Global/BoxingPlayer/EvadeBank/')
    -- locked on he stands further away: he steps in, and the combo goes on
    local home=W.x COP.x=W.x+2.4 reset() for i=1,3 do square(60) run(500) end assert(table.getn(nodes)==3,'locked on: '..table.getn(nodes)) got('LeftCharge') got('RightCharge',2) got('Right2',3) assert(COP.x-W.x<1.3 and COP.x-W.x>1,'steps in: '..(COP.x-W.x))
    -- the game's own punch pushes the move aside once: it comes out all the same
    reset() refuse=1 square(60) run(900) assert(table.getn(nodes)==1) got('LeftCharge') refuse=0 W.x=home COP.x=W.x+1 end
   if s==8 then
    EHP=50 local function flick(wait,ms,y) reset() theirs,hurtN,hurt,SPARKS={},0,0,0 STK={0,y or 1} run(wait) PAD[SQ]=true run(ms) STK={0,0} PAD[SQ]=nil end
    local function theirsIs(what,n) assert(theirs[n or 1] and sfind(theirs[n or 1],what,1,true),what..' / '..tostring(theirs[n or 1])) end
    flick(200,60) run(600) got('P_Striker_A') theirsIs('Front_Float') assert(hurt==13 and SPARKS==0,'wind god fist '..hurt)
    square(60) run(420) square(60) run(420) square(60) run(900) assert(table.getn(nodes)==4,'juggle '..table.getn(nodes)) got('LeftCharge',2) got('RightCharge',3) got('JackieKick',4) theirsIs('Front_Float',3) theirsIs('KNOCKDOWN',4)
    flick(34,60) run(600) got('P_Striker_A') assert(hurt==13 and SPARKS==2,'electric '..hurt)
    BLOCK=true flick(200,60) run(600) assert(hurt==0 and not theirs[1],'blocked') flick(34,60) run(600) assert(hurt==13,'electric goes through a guard') BLOCK=nil
    flick(100,500) run(1500) got('MidKick') got('Right2',2) theirsIs('LEG_') theirsIs('KNOCKDOWN',2)
    flick(700,60,-1) run(900) got('MidKick') assert(not nodes[2]) flick(700,600,-1) run(900) got('UpperCut') theirsIs('Front_Float')
    flick(700,600) run(900) got('KickThrust') reset() theirs={} square(600) run(900) got('Right4') theirsIs('BODYSTUN')
    flick(700,60) run(900) got('LeftCharge') -- running at somebody is not a crouch dash
    W.mission=true flick(200,60) run(600) assert(hurt==13 and not theirs[1],'missions: nobody is thrown around') W.mission=false
   end else assert(not nodes[1],'original') end end
 assert(LOADED.Nemesis==1,'groups are loaded once')
 -- the combo system: taps and holds in a row, counted on the screen
 style(1) assert(flip('Combo system')=='ON') EHP=50 SOFT=true
 reset() theirs={} square(60) run(300) square(600) run(500) got('RightHook') got('UpperCut',2) theirsIs=nil assert(sfind(theirs[1],'Front_Float',1,true)) 
 assert(FIGHTS.C and T-FIGHTS.C.t<400 and sfind(FIGHTS.C.s,'^ 2 '),'counter '..tostring(FIGHTS.C and FIGHTS.C.s)) run(4000) assert(T-FIGHTS.C.t>1000)
 reset() square(60) run(300) square(60) run(300) square(600) run(900) got('KickThrust',3) 
 -- the auto combo, by taps and by itself
 assert(flip('One-button combo')=='Tap') reset() for i=1,6 do square(60) run(420) end assert(table.getn(nodes)==6,'auto tap '..table.getn(nodes)) got('UpperCut',3)
 assert(flip('One-button combo')=='One press') reset() square(60) run(5000) assert(table.getn(nodes)==6,'auto full '..table.getn(nodes)) got('KickThrust',6)
 assert(flip('One-button combo')=='Off')
 -- Jimmy's own punch is stopped as soon as it starts
 reset() cur='/Global/Player/Attacks/Strikes/LightAttacks/Left1' busyT=T+400 run(100) got('/Global/Player') assert(not sfind(cur,'Strikes',1,true))
 cur='/Global/Player/Attacks/Grapples/GrappleAttempt' busyT=T+400 nodes={} run(100) assert(not nodes[1],'his grabs stay')
 -- the guide: every style, every combo, every line short enough; and Jimmy shows one
 for s=1,NS do style(s) go('FIGHT','Combo list')
  local list=COMBAT.list(COMBAT.STYLES[s]) for k=1,table.getn(list) do at(list[k][1]) assert(M.shown.desc) press(X) assert(sfind(SCREEN,'Show me',1,true),SCREEN) press(O) end shut() end
 style(1) reset() go('FIGHT','Combo list') for i=1,3 do press(D) end press(X) at('Show me') press(X) assert(W.ctl==1) run(4000)
 assert(table.getn(nodes)==5,'shown '..table.getn(nodes)) got('UpperCut',2) print('combos ok') GetStickValue=oldStick
 local ld=AreaIsLoading AreaIsLoading=function() return true end run(5000) AreaIsLoading=ld run(500)
 AreaIsLoading=function() return true end LOADED={} run(5000) AreaIsLoading=ld run(1000) assert(LOADED.Russell==1 and LOADED.G_Striker==1,'animations come back after loading')
 PedIsPlaying,PedGetTargetPed,PedGetWeapon=drawn,oldTarget,oldMe print('styles ok')
 -- the closet: its marker comes from the game; a hint once on arrival, and D-pad Down opens the styles right there
 local function opens() PAD[D]=true run(900) PAD[D]=nil run(100) local s=SCREEN for i=1,4 do press(O) if W.ctl==1 then break end end run(3500) assert(W.ctl==1) return s end
 W.area=14 assert(not sfind(opens(),'FIGHTING STYLE',1,true),'no such point in this room') -- POINTLIST is not even there
 local cx,cy,cz=W.x+5,W.y,W.z POINTLIST={_CM_CORONA=77} GetPointList=function(p) assert(p==77) return cx,cy,cz,0,0,0 end
 run(1000) assert(not SCREEN,SCREEN) assert(not sfind(opens(),'FIGHTING STYLE',1,true),'far from the closet')
 cx=W.x+1 run(1000) assert(SCREEN and sfind(SCREEN,'fighting style',1,true),'hint') run(4000) assert(not SCREEN,'hint only once')
 PAD[D]=true run(900) PAD[D]=nil run(100) assert(sfind(SCREEN,'FIGHTING STYLE',1,true)) at('Boxer') press(X) run(300) assert(sfind(SCREEN,'Boxer (Derby): ON',1,true),SCREEN) shut() assert(W.ctl==1) run(3500)
 cz=W.z+8 run(1000) assert(not sfind(opens(),'FIGHTING STYLE',1,true),'another floor') cz=W.z
 W.area=0 run(1000) assert(not sfind(opens(),'FIGHTING STYLE',1,true),'outdoors') GetPointList=function() return nil end print('closet ok') end
-- getting out brakes first and leaves the engine off; car power follows the car and goes back to normal
do W.car=false CARS_NEAR={50} driverIn=false TARGET=-1 FIGHTING=false COP.x=W.x+40 near=nil
 VehicleGetModelId=function(v) return ({[50]=286,[51]=273})[v] end
 CAR.x,CAR.y=W.x+3,W.y tap() assert(W.car==50)
 LOG={} go('CARS','Car power') run(1200) has(table.concat(LOG,' | '),'power 50 x1.5') go('CARS','Unstick car') run(100) has(table.concat(LOG,' | '),'lift 50') shut()
 r=tap() assert(not W.car) has(r,'power 50 x1','engine false') print('car extras ok')
 -- "Drive nearest vehicle" with somebody in it: he gets out first (PedWarpIntoCar above checks the seat is free)
 -- and never the car Jimmy already sits in
 tap() assert(W.car==50) PlayerIsInVehicle=function(v) return W.car==v end go('CARS','Drive nearest vehicle') assert(sfind(SCREEN,'No vehicle nearby',1,true),SCREEN) shut() tap() assert(not W.car)
 driverIn=true LOG={} go('CARS','Drive nearest vehicle') run(2000) has(table.concat(LOG,' | '),'warp out 5','flees 5','warp in 50') assert(W.car==50) tap() assert(not W.car) end
VehicleGetPosXYZ,PlayerGetPosXYZ,PedGetHeading=oldPos,oldXYZ,oldHead VehicleGetModelId=oldModel CARS_NEAR=nil
-- HUD and map
W.area=0 W.h=0 W.money=5 run(400) W.money=12305 -- (the x2 multiplier from above is still on)
run(400) assert(W.money==24605)
LAST.P,LAST.T=nil,nil run(3000) assert(not LAST.P and not LAST.T,'something sent with nothing to show')
go('MAP','Always show map','Clock and money') shut() run(600) -- both switched on
print(LAST.T,LAST.P) assert(LAST.T=='BM@T 12:00 AM  $246.05',LAST.T)
assert(LAST.P=='BM@P '..math.floor(W.x*10+.5)..' '..math.floor(W.y*10+.5)..' 0 1000 85',LAST.P)
W.area=14 run(400) has(LAST.P,' 0 1000 0') W.area=0
go('MAP','Always show map','Clock and money') shut() run(600) LAST.P=nil run(600) assert(not LAST.P) -- both off again
CMD={} go('MAP','Waypoint','Bullworth Academy','School Main') shut() run(700) print(CMD[1],LAST.T,LAST.P) has(CMD[1],'G ') has(LAST.T,'m') has(LAST.P,' 85') -- the map comes up with the waypoint
local _,_,gx,gy=sfind(CMD[1],'G (%-?%d+) (%-?%d+)') CMD={} W.x,W.y=tonumber(gx)/10,tonumber(gy)/10 run(700) assert(CMD[1]=='G','no arrival') assert(sfind(SCREEN,'arrived'))
go('MAP','Always show map') shut() CMD={} run(41000) local pts=0 for _,c in ipairs(CMD) do if ssub(c,1,2)=='L ' then local _,k=sgsub(c,'%d+','') pts=pts+k/2 end end print('landmarks sent',pts) assert(pts>20 and pts<=192)
print('map ok')
-- the fight club: in, countdown, a fight that is won, the prize, a new rank, and out again
PlayerSetPosXYZ=function(x,y,z) W.x,W.y,W.z=x,y,z end PedDelete=function(p) L('delete '..p) end PedSetMaxHealth=function(p,v) L('max '..p..' '..v) end PedSetMinHealth=function(p,v) W.min=v end
PedSetStationary=function(p,v) L('still '..p..' '..tostring(v)) end PedAttack=function(a,b) L('attack '..a..' '..b) end PedClearAllWeapons=function() end PedRequestModel=function() end
PedCreateXYZ=function(m,x,y,z) L('ped '..m) EHP=50 COP.x,COP.y,COP.z=x,y,z return 5 end PedIsModel=function(p,m) return false end PedDismissAlly=function() end PedRecruitAlly=function() end PedMakeAmbient=function() end
VehicleFaceHeading=function() end VehicleSetOwner=function() end PedSetHealth=function(p,h) if p==5 then EHP=h end end GetTotalMissionSuccessCount=function() return 3 end
local function quiet() W.area=0 W.car=false W.mission=false driverIn=false TARGET=-1 FIGHTING=false alive=true W.pp=0 end
quiet() shut() for _,l in ipairs({'Unlimited health','1-hit KO','Super jump'}) do go('CHEATS') local v=val(l) if v=='ON' then press(X) end end shut() EHP=50 run(500)
local home=W.x LOG={} local m0=W.money go('JOBS','Fight club','1. Rookie') run(1500) assert(W.area==54 and BM.busy) assert(FIGHTS.Y and T-FIGHTS.Y.t<400 and sfind(FIGHTS.Y.s,'Rookie',1,true),FIGHTS.Y and FIGHTS.Y.s) assert(W.ctl==0)
run(3000) assert(W.ctl==1) has(table.concat(LOG,' | '),'ped 72','still 5 true','still 5 false','attack 5 0') assert(sfind(FIGHTS.F.s,'|100|Ivan',1,true),FIGHTS.F.s) EHP=0 run(6000)
assert(W.area==0 and math.abs(W.x-home)<.1 and not BM.busy and W.min==0) assert(W.money-m0>=1000,W.money-m0) run(3000) assert(KEPT[103]=='1' and KEPT[121]=='1','rank is kept') 
-- one that is lost, and one he walks out of
go('JOBS','Fight club','2. Brawler') run(4500) W.hp=13 run(5000) assert(W.area==0 and W.hp==200 and CLUB.title()=='Rookie') go('JOBS','Fight club','2. Brawler') run(4500) open() at('Leave') press(X) run(4500) assert(W.area==0 and W.ctl==1 and not BM.busy)
-- practice: in, the right hits in the right order, the next combo, out
quiet() run(500) go('FIGHT') if val('Combo system')=='OFF' then press(X) end go('FIGHT','Combo practice') run(2500) assert(W.area==54 and TRAIN.on() and sfind(FIGHTS.I.s,'FREE',1,true)) press(R) run(300) assert(sfind(FIGHTS.I.s,'1 / ',1,true),FIGHTS.I.s)
local tr=TRAIN.list()[1] for i=2,table.getn(tr) do TRAIN.landed(tr[i]) end run(400) assert(sfind(FIGHTS.Y.s,'DONE',1,true) and TRAIN.done(1)) run(2200) assert(sfind(FIGHTS.I.s,'2 / ',1,true),FIGHTS.I.s) press(U) run(300) assert(sfind(FIGHTS.Y.s,'WATCH',1,true))
open() at('Leave') press(X) run(3000) assert(W.area==0 and not TRAIN.on()) run(3000) assert(KEPT[400]==nil and KEPT[401]=='1') print('club ok')
-- perks, friends, courier, garage
KEPT[100]='500' LIFE.set(100,500) go('ME','Perks','Heavy hands') assert(sfind(SCREEN,'1 / 3',1,true),SCREEN) shut() assert(math.abs(LIFE.damage()-1.15)<.001)
BM.S.money=1 W.money=100000 run(300) go('FRIENDS','Petey','Present: Comic') assert(W.money==99600) press(X) assert(W.money==99600,'one a day') press(O) for i=1,3 do press(D) end shut() LIFE.set(200,50)
W.x,W.y=270,-110 go('FRIENDS','Petey','Hang out: Comic') run(1500) assert(BM.goalName()=='Comic Shop with Petey') assert(STREET.friend==5) W.x,W.y=517,-56 COP.x,COP.y=516,-55 run(6000) assert(not STREET.friend and not BM.goalName()) assert(LIFE.stat('outings')==1)
go('JOBS','Courier job') local g=BM.goalName() assert(g and sfind(g,'Delivery',1,true)) run(500) assert(sfind(FIGHTS.I.s,':',1,true)) local _,_,gx,gy=sfind(CMD[table.getn(CMD)],'G (%-?%d+) (%-?%d+)') W.x,W.y=gx/10,gy/10 run(800) assert(LIFE.stat('couriers')==1)
quiet() CARS_NEAR=nil W.x,W.y=270,-110 go('GARAGE','Buy a vehicle','Taxi') run(1500) assert(KEPT[300] or true) run(6000) assert(KEPT[300]=='286',tostring(KEPT[300])) go('GARAGE','Taxi','Sell') run(3000) assert(KEPT[300]=='0') print('life ok')
-- settings come back: another start of the game
go('FIGHT') assert(val('Fighter controls')=='ON','on from the start') press(X) shut() run(2500) assert(KEPT[17]=='0') UI.loaded=false BM.S.advanced=true run(3000) assert(UI.loaded and BM.S.advanced==false,'comes back as it was') go('FIGHT','Fighter controls') shut() run(2500) assert(KEPT[17]=='1') assert(KEPT[3]=='1','ammo')
-- lock-on
do local kept PedLockTarget=function(a,b,c) kept=b end TARGET=-1 FIGHTING=true COP.x,COP.y,COP.z=W.x+18,W.y,W.z local oldT=PedGetTargetPed PedGetTargetPed=function(p) if p==5 then return 0 end return kept or -1 end alive=true EHP=50
 PAD[10]=true run(600) assert(kept==5 and FIGHTS.Z and T-FIGHTS.Z.t<300 and sfind(FIGHTS.Z.s,'^ 18 '),'lock '..tostring(kept)) PAD[10]=nil run(300) assert(kept==-1)
 -- a tap keeps him, the next one lets go; holding the button longer does not
 local function tapL(ms) PAD[10]=true run(ms or 100) PAD[10]=nil run(300) end
 tapL() assert(kept==5 and LOCK.kept(),'tap') run(8000) assert(kept==5,'stays') assert(not LOCK.on(),'far away the buttons are the game\'s') COP.x=W.x+6 assert(LOCK.on())
 tapL() assert(kept==-1 and not LOCK.kept(),'second tap') tapL(900) assert(kept==-1,'held') tapL() assert(kept==5) tapL(900) assert(kept==-1,'held, then let go')
 -- the menu, and somebody who runs out of reach
 tapL() open() assert(kept==-1) shut() run(400) assert(kept==-1 and not LOCK.kept(),'the menu ends it') tapL() assert(kept==5) COP.x=W.x+40 run(2500) assert(kept==-1 and not LOCK.kept(),'out of reach') COP.x=W.x+6 run(1000) assert(kept==-1)
 -- a weapon needs the button; nobody there: nothing stays on
 local oldW=PedGetWeapon PedGetWeapon=function() return 303 end tapL() run(300) assert(kept==-1,'weapon') PedGetWeapon=oldW W.wep=-1
 COP.x=W.x+60 tapL() run(1500) COP.x=W.x+6 run(1000) assert(kept==-1 and not LOCK.kept(),'nobody there')
 -- the other two ways
 BM.S.lk_mode='Hold' tapL() assert(kept==-1) PAD[10]=true run(500) assert(kept==5) PAD[10]=nil run(300) assert(kept==-1)
 BM.S.lk_mode='Press' tapL(900) assert(kept==5 and LOCK.kept(),'press') PAD[10]=true run(200) assert(kept==-1 and not LOCK.on(),'off at once') run(600) assert(kept==-1) PAD[10]=nil run(300) assert(kept==-1) BM.S.lk_mode='Tap or hold'
 -- the rush, as Mario; a wall ends it; switched off he stays where he is
 local _,mario=COMBAT.find('Mario') FIGHT.choose(mario) run(1500) local set,node,play,hurtF,face,fx=PlayerSetPosSimple,PedSetActionNode,PedIsPlaying,PedApplyDamage,PedFaceObjectNow,EffectCreate
 local n,hits,wall,big,busy={},0,nil,0,0 PedFaceObjectNow=function() end EffectCreate=function() end
 PlayerSetPosSimple=function(x,y,z) big=math.max(big,math.abs(x-W.x)) if not wall or x<wall then W.x=x end W.y,W.z=y,z end
 PedSetActionNode=function(p,t) if p==0 then table.insert(n,t) busy=T+400 end end PedIsPlaying=function(p,t) return p==0 and T<busy and sfind(n[table.getn(n)] or '',t..'/',1,true)==1 end PedApplyDamage=function(p,d) hits=hits+d end
 local home=W.x local function go2(b) n,hits,big={},0,0 W.x=home run(1500) PAD[b]=true run(60) PAD[b]=nil run(1800) end
 tapL() assert(LOCK.kept()) go2(6) assert(table.getn(n)==1 and COP.x-W.x<1.3 and COP.x-W.x>1 and big<=0.31,'rush '..(COP.x-W.x)..' '..big)
 go2(9) assert(hits==18 and COP.x-W.x<1.3,'forward smash '..hits) go2(8) assert(hits==5 and W.x==home,'fireball '..hits)
 wall=home+2 go2(6) assert(W.x<wall and big<=0.31,'wall') wall=nil
 BM.S.lk_dash=false go2(6) assert(W.x==home,'no rush') BM.S.lk_dash=true tapL() assert(kept==-1) go2(6) assert(W.x==home,'not locked on')
 PlayerSetPosSimple,PedSetActionNode,PedIsPlaying,PedApplyDamage,PedFaceObjectNow,EffectCreate=set,node,play,hurtF,face,fx run(2500) assert(KEPT[56]=='0' and KEPT[33]=='1')
 -- somebody disappears in the middle of a blow: nobody may ask about him any more, the Vita game crashes then
 do local oldP,oldV,gone,asked=PedIsPlaying,PedIsValid,false,0 PedIsValid=function(p) return not (gone and p==5) end
  PedIsPlaying=function(p,t) if p==5 then asked=asked+1 if gone then print('ASKED ABOUT SOMEBODY WHO IS GONE') os.exit(1) end end return oldP(p,t) end
  local oldS=PedSetActionNode PedSetActionNode=function() end COP.x=W.x+1 tapL() for _,b in ipairs({6,9}) do for wait=33,500,66 do gone=false run(700) PAD[b]=true run(60) PAD[b]=nil run(wait) gone=true run(700) end end gone=false run(600) assert(asked>0)
  LOCK.release() PedIsPlaying,PedIsValid,PedSetActionNode=oldP,oldV,oldS end
 PedGetTargetPed=oldT FIGHTING=false print('lock ok') end
quiet() CARS_NEAR=nil
-- fighter controls: jump, guard and parry, footwork, throws, power, K.O., locking on by itself, the camera from the side
do quiet() shut() W.mission=false W.wep=-1 W.x,W.y,W.z,W.hp=270,-110,6.4,200 FIGHT.choose(1) run(4000) BM.S.foes='Off' BM.S.lk_auto='Off' BM.S.camera='Off' BM.S.advanced=true BM.S.tri=false BM.S.knock=true
 local SQ,TR,CI,XX,RB=6,9,8,7,12 if BM.S.auto~='Off' then BM.S.auto='Off' end
 local old={} for _,k in ipairs({'PedLockTarget','PedGetTargetPed','PlayerSetPosSimple','PedSetActionNode','PedIsPlaying','PedApplyDamage','PedFaceObjectNow','EffectCreate','GetStickValue','PedSetEffectedByGravity','PedGetWeapon','PedIsDead','PedFindInAreaXYZ','PedGetMaxHealth','CameraSetXYZ','CameraReturnToPlayer'}) do old[k]=_G[k] end
 PedGetWeapon=function() return -1 end
 local kept,mine,theirs,cur,busyT,react,hurt,atk,held=nil,{},{},'',0,0,0,false,false local FLOOR,grav,vz,top=6.4,true,0,0
 local hers='' PedLockTarget=function(a,b) kept=b end PedGetTargetPed=function(p) if p==5 then return 0 end return kept and kept>=0 and kept or -1 end FIGHTING=true alive=true EHP=100
 PedIsDead=function(p) return p==5 and EHP<=0 end PedGetMaxHealth=function(p) if p==5 then return 100 end return 200 end
 PlayerSetPosSimple=function(x,y,z) W.x,W.y,W.z=x,y,z end PedFaceObjectNow=function() end EffectCreate=function() end
 PedSetEffectedByGravity=function(p,v) grav=v if not v then vz=0 end end
 PedSetActionNode=function(p,n) if p==0 then table.insert(mine,n) cur=n busyT=T+400 if n=='/Global/Player' then busyT=0 end else table.insert(theirs,n) hers=n react=T+700 end end
 PedIsPlaying=function(p,n) if p==0 then if held and n=='/Global/HitTree' then return true end return T<busyT and sfind(cur..'/',n..'/',1,true)==1 end
  if T<react and sfind(hers..'/',n..'/',1,true)==1 then return true end
  return p==5 and (n=='/Global/G_Melee_A' or atk and n=='/Global/G_Melee_A/Offense') end
 PedApplyDamage=function(p,d) hurt=hurt+d EHP=EHP-d end
 local ST={[16]=0,[17]=0,[18]=0,[19]=0} GetStickValue=function(b) return ST[b] or PAD[b] and 1 or 0 end
 -- he falls whenever the script doesn't hold him
 local function step(ms) local e=T+ms while T<e do run(33) if grav and W.z>FLOOR then vz=vz-9.8*.033 W.z=math.max(FLOOR,W.z+vz*.033) if W.z==FLOOR then vz=0 end end top=math.max(top,W.z) end end
 local function tap(b,ms) PAD[b]=true step(ms or 60) PAD[b]=nil step(40) end
 local function push(x,y) ST[16],ST[17]=x,y step(60) ST[16],ST[17]=0,0 step(60) end
 local function last() return mine[table.getn(mine)] or '' end
 local function fresh() step(2600) mine,theirs,hurt={},{},0 COP.x,COP.y,COP.z=W.x+1.2,W.y,W.z EHP=100 W.hp=200 end
 local function has(list,w) for _,n in ipairs(list) do if sfind(n,w,1,true) then return true end end end
 COP.x,COP.y,COP.z=W.x+1.2,W.y,W.z step(500) tap(10,100) step(300) assert(kept==5 and COMBAT.advanced(),'locked on')
 -- jumping: once, up and down; X over and over, whatever ends the jump early, never gets him higher than one jump
 fresh() top=0 tap(XX) step(150) assert(COMBAT.jumping() and W.z>FLOOR+.5,'jumps') step(1500) assert(W.z==FLOOR and not COMBAT.jumping()) assert(top<FLOOR+1.3,top)
 for how=1,5 do top=0 for i=1,60 do tap(XX,40) step(math.mod(i*37,170)) if how==2 then tap(10,60) elseif how==3 then held=true step(40) held=false elseif how==4 then BM.S.advanced=not BM.S.advanced step(40) BM.S.advanced=true elseif how==5 and COMBAT.jumping() then COMBAT.release() end end
  assert(top<FLOOR+1.75,'climbs '..how..': '..(top-FLOOR)) print('highest',how,top-FLOOR) step(3000) assert(W.z==FLOOR and grav) if not LOCK.kept() then tap(10,100) step(300) end end
 fresh() tap(XX) step(1300) tap(XX) step(100) assert(COMBAT.jumping(),'and again, once he stands') step(1500)
 -- guard: a blow costs one point; just in time it is a parry and the next hit a counter; R alone hits nobody
 fresh() PAD[RB]=true step(600) assert(not mine[1] and sfind(FIGHTS.I.s,'GUARD',1,true)) atk=true step(80) W.hp=180 step(60) assert(W.hp>=199,'guarded '..W.hp) held=true step(60) assert(last()=='/Global/Player','stays on his feet') held=false atk=false step(400) assert(not has(theirs,'Breaker')) PAD[RB]=nil step(900)
 fresh() local p0=COMBAT.power() atk=true PAD[RB]=true step(166) assert(has(theirs,'Breaker') and COMBAT.power()>=p0+25,'parry '..COMBAT.power()-p0) assert(sfind(FIGHTS.Y.s,'PARRY',1,true)) PAD[RB]=nil atk=false step(100) tap(SQ) step(500) assert(has(theirs,'BODYSTUN') or has(mine,'KickThrust'),'counter '..last())
 -- without a guard it hurts, and that fills the meter
 fresh() p0=COMBAT.power() W.hp=170 step(100) assert(W.hp==170 and COMBAT.power()>p0)
 -- footwork
 fresh() COP.x=W.x+5 local x0=W.x push(0,1) push(0,1) step(500) assert(COP.x-W.x<1.6 and COP.x-W.x>1,'dash '..COP.x-W.x) assert(not mine[1])
 fresh() push(0,-1) assert(not mine[1],'once is walking') push(0,-1) assert(has(mine,'Evade/Back')) fresh() push(1,0) push(1,0) assert(has(mine,'Evade/Left')) fresh() push(-1,0) push(-1,0) assert(has(mine,'Evade/Right')) fresh() push(0,-1) step(500) push(0,-1) assert(not mine[1],'too slow')
 -- throw, power move, super, breaker
 fresh() PAD[RB]=true step(60) tap(SQ) step(700) PAD[RB]=nil assert(has(theirs,'KNOCKDOWN') and hurt>=9,'throw '..hurt)
 COMBAT.use(COMBAT.STYLES[1]) fresh() local function power(n) while COMBAT.power()<n do COMBAT.parried(T) end end
 power(300) fresh() PAD[RB]=true step(60) tap(CI) step(900) PAD[RB]=nil assert(COMBAT.power()<=209 and COMBAT.power()>=200 and hurt>=16,'power move '..hurt..' '..COMBAT.power())
 power(300) fresh() EHP=500 PAD[RB]=true step(60) tap(TR) PAD[RB]=nil assert(COMBAT.power()==0) assert(sfind(FIGHTS.Y.s,'SUPER',1,true)) W.hp=150 step(60) assert(W.hp==200,'nothing hurts him') step(6000) assert(table.getn(mine)>=7 and hurt>25,'super '..table.getn(mine)..' '..hurt) assert(COMBAT.power()<40,'it does not pay for itself '..COMBAT.power()) print('super',hurt,table.getn(mine))
 fresh() power(50) while COMBAT.power()>=100 do break end mine={} PAD[RB]=true step(60) tap(TR) PAD[RB]=nil step(300) if COMBAT.power()<300 then assert(not has(mine,'RightHook') or EHP<=20) end
 power(150) fresh() held=true PAD[RB]=true step(60) tap(XX) PAD[RB]=nil held=false assert(has(theirs,'KNOCKDOWN') and sfind(FIGHTS.Y.s,'BREAKER',1,true))
 -- one bar ends somebody who can hardly stand: K.O.
 power(120) fresh() EHP=12 step(300) assert(sfind(FIGHTS.I.s,'FINISH',1,true),FIGHTS.I.s) assert(sfind(FIGHTS.F.s,'|12|',1,true) and T-FIGHTS.F.t<300,FIGHTS.F.s) PAD[RB]=true step(60) tap(TR) PAD[RB]=nil for i=1,40 do if EHP<=0 then break end step(100) end assert(EHP<=0,EHP) step(300) assert(sfind(FIGHTS.Y.s,'K.O.',1,true) and T-FIGHTS.Y.t<300,FIGHTS.Y.s) LOCK.release()
 -- locks on by himself when he hits back, lets go when it is over, and not again right after a press of L
 EHP=100 COP.x=W.x+2 step(3000) assert(kept==-1 or kept==nil or not LOCK.kept()) BM.S.lk_auto='When I attack' step(1000) assert(not LOCK.kept()) tap(SQ) step(200) assert(LOCK.kept() and kept==5,'by himself') tap(10,100) step(200) assert(not LOCK.kept()) tap(SQ) step(300) assert(not LOCK.kept(),'he said no') step(4500) tap(SQ) step(200) assert(LOCK.kept())
 COP.x=W.x+9 step(500) assert(not LOCK.kept(),'walked away') COP.x=W.x+2 BM.S.lk_auto='Always' step(800) assert(LOCK.kept()) FIGHTING=false PedGetTargetPed=function(p) if p==5 then return -1 end return kept or -1 end step(3500) assert(not LOCK.kept(),'it is over') FIGHTING=true
 PedGetTargetPed=function(p) if p==5 then return 0 end return kept and kept>=0 and kept or -1 end BM.S.lk_mode='Hold' step(600) assert(LOCK.kept(),'with Hold too') BM.S.lk_mode='Tap or hold'
 -- the camera: off in the street, from the side when it is always on; forward is then towards him on the screen; back to the game's with a menu
 local cam,ret=nil,0 CameraSetXYZ=function(x,y,z,a,b,c) cam={x,y,z,a,b,c} end CameraReturnToPlayer=function() ret=ret+1 end
 BM.S.camera='Fight club' step(500) assert(not cam) BM.S.camera='Always' fresh() step(1500) assert(cam,'camera') local side=math.abs(cam[2]-W.y) assert(side>3 and math.abs(cam[1]-(W.x+.6))<.3,'from the side '..side)
 local right=(cam[5]-cam[2])*1 COP.x=W.x+5 local s=-1 if cam[5]<cam[2] then s=1 end push(s,0) push(s,0) step(500) assert(not has(mine,'Evade') and COP.x-W.x<1.6,'forward is sideways on the stick '..COP.x-W.x..' '..last())
 local n=ret open() assert(ret==n+1) shut() BM.S.camera='Off' step(1000) cam=nil step(300) assert(not cam)
 -- the ninja things: changing places just too late, charging, heavy blows that send them sliding, three ways to end a combo
 do local near,set0=FOE.near,PedSetPosXYZ PedSetPosXYZ=function(p,x,y,z) assert(p==5 and z) COP.x,COP.y,COP.z=x,y,z end FOE.near=function() return {5} end FIGHT.choose(1) EHP=100
  step(30000) assert(COMBAT.marks()==4,'four '..COMBAT.marks())
  fresh() step(400) local x0,cx=W.x,COP.x held=true W.hp=170 step(99) PAD[RB]=true step(60) assert(W.x==cx and COP.x==x0,'changed places '..W.x..' '..COP.x) assert(W.hp==200,'unhurt '..W.hp) assert(COMBAT.marks()==3,COMBAT.marks()) step(60) assert(sfind(FIGHTS.Y.s,'SUBSTITUTION',1,true),FIGHTS.Y.s) held=false PAD[RB]=nil step(900) assert(W.hp==200)
  fresh() x0=W.x held=true W.hp=170 step(600) PAD[RB]=true step(60) assert(W.x==x0 and COMBAT.marks()>=3 and W.hp==170,'too late') held=false PAD[RB]=nil
  fresh() x0=W.x W.mission=true held=true step(99) PAD[RB]=true step(60) assert(W.x==x0,'not in missions') held=false PAD[RB]=nil W.mission=false
  step(30000) for i=1,6 do fresh() held=true step(99) PAD[RB]=true step(60) held=false PAD[RB]=nil end assert(COMBAT.marks()<=2 and COMBAT.marks()>=0,'used up '..COMBAT.marks()) step(8000) local k=COMBAT.marks() step(7100) assert(COMBAT.marks()==math.min(4,k+1),'comes back')
  -- charging: the meter goes up, there is no guard meanwhile, and the phone stays in his pocket
  COMBAT.pay(COMBAT.power()) fresh() PAD[RB]=true PAD[2]=true step(1500) assert(COMBAT.power()>=25 and COMBAT.power()<=50,'charged '..COMBAT.power()) assert(not COMBAT.guard(T),'open') assert(not PHONE.busy()) PAD[2]=nil step(100) assert(COMBAT.guard(T),'guards again') PAD[RB]=nil step(300) assert(not PHONE.busy())
  -- knockback: along the line of the blow, 1 to 3 m; a wall stops it and hurts; off = he stays
  local function shove() fresh() ST[17]=1 step(60) tap(TR) ST[17]=0 step(2000) end
  fresh() x0=COP.x shove() assert(has(theirs,'KNOCKDOWN'),last()) local far=COP.x-W.x print('slides',far) assert(far>2 and far<4.5,'slides '..far)
  local setP=PedSetPosXYZ local wall=W.x+1.7 PedSetPosXYZ=function(p,x,y,z) setP(p,math.min(x,wall),y,z) end shove() assert(has(theirs,'BODYSTUN') and COP.x<=wall+.01 and sfind(FIGHTS.Y.s,'WALL HIT',1,true),'wall '..COP.x-W.x) PedSetPosXYZ=setP
  BM.S.knock=false shove() local still=COP.x-W.x assert(still<1.6,'stays '..still) BM.S.knock=true
  W.mission=true shove() assert(COP.x-W.x<1.6,'not in missions') W.mission=false
  -- enders
  local function ender(x,y) EHP=100 fresh() tap(SQ,40) step(380) tap(SQ,40) step(60) ST[16],ST[17]=x,y step(40) tap(SQ,40) step(1200) ST[16],ST[17]=0,0 return table.concat(theirs,' ') end
  local a,b,c=ender(0,1),ender(0,-1),ender(1,0) assert(sfind(a,'KNOCKDOWN',1,true),'forward '..a) assert(sfind(b,'Front_Float',1,true),'back '..b) assert(sfind(c,'BODYSTUN',1,true),'side '..c)
  -- stuns: held for as long as they should be, ended by 0, not in missions, off with the setting, and nobody asks about somebody who is gone
  do local function dazes() local n=0 for _,v in ipairs(theirs) do if sfind(v,'BODYSTUN',1,true) then n=n+1 end end return n end
   fresh() COMBAT.stun(T,5,2000) step(2000) local n=dazes() assert(n>=2,'held '..n) step(1500) assert(dazes()==n,'over')
   fresh() COMBAT.stun(T,5,2000) step(300) COMBAT.stun(T,5,0) n=dazes() step(1700) assert(dazes()==n,'ended')
   fresh() W.mission=true COMBAT.stun(T,5,2000) step(1200) W.mission=false assert(dazes()==0,'not in missions')
   fresh() local oV,oP=PedIsValid,PedIsPlaying COMBAT.stun(T,5,2000) step(300) PedIsValid=function(p) return p~=5 end PedIsPlaying=function(p,x) assert(p~=5,'asked about somebody who is gone') return oP(p,x) end step(1200) PedIsValid,PedIsPlaying=oV,oP
   local _,old=COMBAT.find(FIGHT.style().name) local _,ryu=COMBAT.find('Ryu') FIGHT.choose(ryu) step(1500)
   fresh() EHP=1000 tap(TR) step(2600) assert(dazes()>=2,'Focus Attack '..dazes()) BM.S.stun=false fresh() EHP=1000 tap(TR) step(2600) assert(dazes()==1,'off '..dazes()) BM.S.stun=true
   FIGHT.choose(old) step(1500) EHP=100 print('stuns ok') end
  FOE.near,PedSetPosXYZ=near,set0 print('ninja ok') end
 -- the modern HUD: nothing at all with an old plugin; with the new one the game's two meters are hidden, but never in missions
 do local shown={} local oldT=ToggleHUDComponentVisibility ToggleHUDComponentVisibility=function(i,v) assert(i<23 or i>37,'never the social prompts') shown[i]=v end
  fresh() assert(not FIGHTS.W and shown[4]==nil and not HUD.skills(),'old plugin')
  HUDV='2' for i=1,20 do local n,v=debug.getupvalue(HUD.there,i) if n=='H' then v.there=nil end end
  fresh() step(300) print('hud',FIGHTS.W.s,FIGHTS.J.s) assert(sfind(FIGHTS.W.s,'^ 100 %d+ %d [01]|%$%d+%.%d%d|%d+:%d%d [AP]M|'),FIGHTS.W.s) assert(sfind(FIGHTS.J.s,'^ [01] [01] [01] [01] %d [01]$'),FIGHTS.J.s) assert(shown[4]==false and shown[0]==false)
  local i0=FIGHTS.I.t PAD[RB]=true step(500) PAD[RB]=nil assert(FIGHTS.I.t==i0,'the buttons are on the screen already')
  W.mission=true step(300) assert(shown[4]==true and shown[0]==true,'back in missions') local t0=FIGHTS.W.t step(500) assert(FIGHTS.W.t==t0) W.mission=false step(300) assert(shown[4]==false)
  assert(shown[11]==false and shown[13]==false and shown[20]==false and shown[6]==false and shown[15]==false,'the whole game HUD, the class clock too')
  -- the HUD part test gives back what was there, and only that
  do local oV,oT=HUDComponentGetVisibility,ToggleHUDComponentVisibility local vis={[7]=false,[43]=false,[9]=true}
   HUDComponentGetVisibility=function(i) return vis[i] or false end ToggleHUDComponentVisibility=function(i,v) vis[i]=v end
   BM.S.hudtest='9' step(200) assert(vis[9]==false,'hidden') for _,id in ipairs({'7','43','Off'}) do BM.S.hudtest=id step(200) end
   assert(vis[9]==true,'back') assert(vis[7]==false and vis[43]==false,'was not there before') HUDComponentGetVisibility,ToggleHUDComponentVisibility=oV,oT end
  -- the two clocks as the real game has them: not locked, they show whatever was asked; hidden means hidden and locked, and all of it goes back
  do local oV,oT,oL,oG=HUDComponentGetVisibility,ToggleHUDComponentVisibility,ToggleHUDComponentLocked,HUDComponentGetLocked local vis,lock={},{[20]=true}
   HUDComponentGetVisibility=function(i) if (i==6 or i==15) and not lock[i] then return true end return vis[i]~=false end ToggleHUDComponentVisibility=function(i,v) vis[i]=v end
   HUDComponentGetLocked=function(i) return lock[i] or false end ToggleHUDComponentLocked=function(i,v) lock[i]=v end
   local on=BM.S.hud BM.S.hud='Classic' step(200) BM.S.hud='Modern' step(300) for _,i in ipairs({0,4,6,11,13,15,20}) do assert(not HUDComponentGetVisibility(i),'still there: '..i) end
   BM.S.hudtest='6' step(200) BM.S.hudtest='Off' step(200) assert(not HUDComponentGetVisibility(6),'after the part test') assert(not lock[20] and lock[6] and lock[15])
   for i=0,47 do lock[i],vis[i]=false,false end lock[20]=false step(100) for _,i in ipairs({6,15}) do assert(not HUDComponentGetVisibility(i),'back after a knockout: '..i) end lock[20]=true -- what CHud::Reset does
   W.mission=true step(300) assert(not lock[6] and not lock[15] and lock[20] and HUDComponentGetVisibility(6) and HUDComponentGetVisibility(4),'as before') W.mission=false BM.S.hud=on
   HUDComponentGetVisibility,ToggleHUDComponentVisibility,ToggleHUDComponentLocked,HUDComponentGetLocked=oV,oT,oL,oG step(300) print('clock ok') end
  -- the weapon wheel: hold D-pad Left, right stick to a slot, Circle for the next, let go to take it; a tap goes back
  do local has,set,wp={[303]=true,[306]=true,[300]=true},{},-1 local oPH,oSW,oGW,oGS,oCtl=PlayerHasWeapon,PedSetWeapon,PedGetWeapon,GetStickValue,PlayerSetControl
   local RS,ctl={0,0},1 PlayerHasWeapon=function(id) return has[id] or false end PedGetWeapon=function() return wp end PedSetWeapon=function(p,id,n) wp=id table.insert(set,id) end
   PlayerSetControl=function(v) ctl=v end GetStickValue=function(b,p) if b==18 then return RS[1] end if b==19 then return RS[2] end return oGS(b,p) end
   local held0=held held=false FIGHT.release() step(200) COP.x=W.x+80 step(3000) assert(not LOCK.on() and not COMBAT.aiming(),'not locked') PAD[0]=true step(400) assert(ctl==0 and WHEEL.open(),'open') RS={-0.7,0.7} step(200) assert(sfind(FIGHTS.V.s,'^ 1|Fists||Slingshot|',1),FIGHTS.V.s)
   PAD[8]=true step(60) PAD[8]=nil step(60) assert(sfind(FIGHTS.V.s,'Super Sling',1,true) and sfind(FIGHTS.V.s,'2 of 2',1,true),FIGHTS.V.s) RS={0,0} PAD[0]=nil step(100)
   assert(wp==306 and ctl==1 and not WHEEL.open(),'took it '..wp) step(300) assert(sfind(FIGHTS.W.s,'|Super Sling|',1,true),FIGHTS.W.s)
   PAD[0]=true step(400) RS={1,0} step(100) RS={0,0} PAD[0]=nil step(100) assert(wp==300,'melee, on the left '..wp)
   PAD[0]=true step(100) PAD[0]=nil step(100) assert(wp==306,'a tap goes back '..wp)
   has[300]=nil has[357]=true PAD[0]=true step(400) RS={1,0} step(100) assert(sfind(FIGHTS.V.s,'of 2',1,true),'the dropped bat is kept '..FIGHTS.V.s) PAD[11]=true step(60) PAD[11]=nil step(60)
   PAD[7]=true step(60) PAD[7]=nil step(60) assert((wp==300 or wp==357) and not WHEEL.open(),'L, then Cross takes it '..wp) RS={0,0} step(100) assert(not WHEEL.open(),'shut while D-pad Left is held') PAD[0]=nil step(100)
   PAD[0]=true step(400) RS={-0.7,0.7} step(100) RS={0,0} step(100) assert(wp==306 and not WHEEL.open(),'letting go of the stick takes it '..wp) PAD[0]=nil step(100)
   PAD[0]=true step(400) assert(WHEEL.open()) WHEEL.update(T,false) assert(ctl==1 and not WHEEL.open(),'a menu or a fight closes it') PAD[0]=nil step(100)
   PlayerHasWeapon,PedSetWeapon,PedGetWeapon,GetStickValue,PlayerSetControl=oPH,oSW,oGW,oGS,oCtl COP.x=W.x+1.2 held=held0 step(500) print('wheel ok') end
  -- difficulty (options.lua): a preset sets five settings, damage taken is scaled, weather and day length go to the game
  do local S=BM.S local o={S.take,S.give,S.foes,S.levels,S.st_smart} local rates={} local oT=ClockSetTickRate ClockSetTickRate=function(a,b) table.insert(rates,a) end
   local wset={} local oW=WeatherSet WeatherSet=function(n) table.insert(wset,n) end WeatherGet=function() return wset[table.getn(wset)] or -1 end
   S.take,S.give,S.foes,S.levels,S.st_smart=1,1,'Normal','Normal','Smart'
   W.hp=150 step(100) S.take=0.5 W.hp=110 step(100) assert(W.hp==130,'half the damage '..W.hp) S.take=2 W.hp=150 step(100) W.hp=140 step(100) assert(W.hp==130,'twice the damage '..W.hp)
   S.take=1 S.weather='Rain' step(1200) assert(wset[table.getn(wset)]==2,'rain') S.weather="Bully's own" S.day='4x as long' step(1200) assert(rates[table.getn(rates)]==15,'a longer day '..tostring(rates[table.getn(rates)]))
   S.day='Normal' step(1200) S.take,S.give,S.foes,S.levels,S.st_smart=o[1],o[2],o[3],o[4],o[5] ClockSetTickRate=oT WeatherSet=oW print('options ok') end
  BM.S.hud='Classic' step(300) assert(shown[4]==true) BM.S.hud='Modern' step(300) BM.S.hud='Classic' step(100) ToggleHUDComponentVisibility=oldT print('hud ok') end
 -- tekken: 10-hit combos, dashes, directions, the unblockable, somebody else, rage
 local two=false PedFindInAreaXYZ=function() if two then return true,0,5,6 end return true,0,5 end local oldPos,oldIn,oldTree,fac=PedGetPosXYZ,PedIsInCombat,PedGetTargetPed,PedGetFaction local O2={x=0,y=0} local oldV=PedIsValid PedIsValid=function(p) return p==6 or oldV(p) end
 PedGetPosXYZ=function(p) if p==6 then return O2.x,O2.y,W.z end return oldPos(p) end PedIsInCombat=function(p) if p==6 then return two end return oldIn(p) end PedGetTargetPed=function(p) if p==6 then return 0 end return oldTree(p) end
 local oldD=PedApplyDamage local who={} PedApplyDamage=function(p,d) who[p]=(who[p] or 0)+d return oldD(p,d) end
 local ids,oldL={},TRAIN.landed TRAIN.landed=function(id) table.insert(ids,id) end
 local function ready(name) local _,i=COMBAT.find(name) FIGHT.choose(i) step(1500) W.hp=200 if not LOCK.kept() then tap(10,100) step(300) end fresh() EHP=1000 ids,who={},{} assert(LOCK.kept() and COMBAT.advanced(),name) end
 local function hits(w) for _,i in ipairs(ids) do if i==w then return true end end end
 local function dash() push(0,1) push(0,1) end
 local order={['Mishima (Kazuya)']={2,1,2,2,3,4,4,3,2,1},['Jin Kazama']={2,3,3,3,2,1,2,3,4,2},['King']={1,2,1,1,2,4,4,4,1,3},['Heihachi Mishima']={2,1,2,2,3,4,4,1,2,1},['Paul Phoenix']={1,2,3,2,1,2,1,4,2,1}}
 local lows={['Mishima (Kazuya)']={[7]=1,[8]=1},['Jin Kazama']={[2]=1,[9]=1},['Heihachi Mishima']={[7]=1},['Paul Phoenix']={[8]=1},['King']={[6]=1,[7]=1,[8]=1}}
 for _,n in ipairs({'Mishima (Kazuya)','Jin Kazama','Heihachi Mishima','Paul Phoenix','King'}) do local st=COMBAT.find(n) assert(st.special.ten10 and not st.special.ten11) assert((st.special.ten10.through==true)==(n=='Mishima (Kazuya)'),n..' last blow') for i=1,9 do assert(not st.special['ten'..i].through) end
  if order[n] then for i=1,9 do local want=({'LeftCharge','RightCharge','JackieKick','JackieKick'})[order[n][i]] if lows[n][i] then assert(order[n][i]>2) want='MidKick' end assert(sfind(st.special['ten'..i][2],want,1,true),n..i) end end
  ready(n) COP.x=W.x+3 dash() tap(TR) for i=1,60 do tap(math.mod(i,2)==0 and SQ or TR,50) step(60) if hits('ten10') then break end end step(900)
  for i=1,10 do assert(ids[i]=='ten'..i,n..' blow '..i..': '..tostring(ids[i])) end assert(has(theirs,'KNOCKDOWN') and hurt>25 and hurt<70,n..hurt) print('10 hits',n,hurt) end
 ready('Mishima (Kazuya)') dash() tap(TR) step(300) tap(SQ) step(2500) tap(SQ) step(700) assert(hits('ten2') and not hits('ten3') and sfind(last(),'LeftCharge',1,true),'out of rhythm: it starts over '..table.concat(ids,' '))
 ready('Mishima (Kazuya)') dash() step(150) tap(SQ) step(900) assert(hits('wind') or hits('electric'),table.concat(ids,' ')) ready('Mishima (Kazuya)') push(0,1) ST[17]=1 PAD[SQ]=true step(33) PAD[SQ]=nil step(40) ST[17]=0 step(900) assert(hits('electric'),'electric '..table.concat(ids,' ')) ready('Mishima (Kazuya)') dash() step(150) tap(CI) step(900) assert(hits('demon'))
 ready('Mishima (Kazuya)') ST[17]=-1 step(60) tap(TR) ST[17]=0 step(300) assert(not mine[1],'it takes a while') react,hers=T+1500,'/Global/HitTree/Standing/BlockHits' step(1800) assert(hurt>=24 and has(theirs,'KNOCKDOWN'),'unblockable '..hurt)
 ready('Brawler') local function dir(x,y,b) ready('Brawler') ST[16],ST[17]=x,y step(60) tap(b) ST[16],ST[17]=0,0 step(1200) return last() end
 assert(sfind(dir(1,0,SQ),'BackCharge',1,true)) assert(sfind(dir(0,1,TR),'KickThrust',1,true)) assert(sfind(dir(0,-1,TR),'UpperCut',1,true)) assert(sfind(dir(1,0,TR),'JackieKick',1,true)) assert(sfind(dir(0,1,SQ),'RightHook',1,true),'close by it stays the combo')
 ready('Brawler') COP.x=W.x+2.6 ST[17]=1 tap(SQ) ST[17]=0 step(350) assert(has(mine,'Heavy1'),'lunge '..last()) step(150) tap(SQ) step(700) assert(hits('dir') and sfind(last(),'OverHand',1,true),'the combo goes on '..table.concat(ids,' '))
 ready('Brawler') dash() tap(TR) step(1200) assert(sfind(last(),'HeavyKnee',1,true)) -- and out of a dash
 ready('Brawler') two=true O2.x,O2.y=W.x,W.y+1.3 ST[16]=1 step(60) tap(SQ) ST[16]=0 step(1200) assert(who[6] and not who[5] and kept==5,'somebody else') O2.y=W.y-1.3 who={} fresh() ST[16]=1 step(60) tap(SQ) ST[16]=0 step(1200) assert(who[5] and not who[6],'he is on the other side') two=false
 ready('Brawler') W.hp=40 step(200) assert(sfind(FIGHTS.F.s,'RAGE',1,true)) local pw=COMBAT.power() PAD[RB]=true step(60) tap(TR) PAD[RB]=nil assert(sfind(FIGHTS.Y.s,'RAGE ART',1,true)) step(6000) W.hp=40 COMBAT.use(COMBAT.STYLES[1]) step(300) while COMBAT.power()>=300 do break end mine={} PAD[RB]=true step(60) tap(TR) PAD[RB]=nil step(200) assert(not mine[1] or sfind(FIGHTS.Y.s,'SUPER',1,true),'free only once') W.hp=200 step(200)
 -- the strings of the Tekken fighters: every one of them comes out with its own buttons, staggers until the last blow, and by itself as well
 do local ST_={f={0,1},F={0,1},s={1,0},S={1,0}} local C_,n_={L1='L',L2='L',L3='L',finisher='H'},0
  for _,n in ipairs({'Mishima (Kazuya)','Jin Kazama','Heihachi Mishima','Paul Phoenix','King'}) do local st=COMBAT.find(n) local seen={}
   for _,k in ipairs({'L','LL','LLL','LH','f','s','F','S'}) do assert(st.strings[k],n..' '..k) end
   for k,mv in pairs(st.strings) do assert(mv.hurt>0 and mv.hurt<14.5,n..k..mv.hurt) assert(not mv.through and not mv.spark) end
   for _,t in ipairs(COMBAT.list(st)) do assert(not seen[t[1]],n..' twice '..t[1]) seen[t[1]]=true
    if sfind(t[1],'String ',1,true) or t[1]=='Finisher' then n_=n_+1 local want=table.concat(t,' ',2)
     ready(n) for i=2,table.getn(t) do local id=t[i] local how=COMBAT.how(st,id) local d=ST_[id] if d then ST[16],ST[17]=d[1],d[2] step(60) end
       tap(sfind(how,'Triangle',1,true) and TR or SQ,40) ST[16],ST[17]=0,0 for j=1,50 do if table.getn(ids)>=i-1 then break end step(33) end
       if i<table.getn(t) then assert(not has(theirs,'KNOCKDOWN') and not has(theirs,'LEG_FRONT'),n..' '..t[1]..' down too early at '..i) end end
     step(500) assert(table.concat(ids,' ')==want,n..' '..t[1]..': '..table.concat(ids,' ')..' / '..want) assert(has(theirs,'KNOCKDOWN') or has(theirs,'LEG_FRONT'),n..' '..t[1]..' ends it') assert(hurt>5 and hurt<32,n..t[1]..hurt)
     ready(n) local ids2={} for i=2,table.getn(t) do table.insert(ids2,t[i]) end COMBAT.play(ids2) step(6000) assert(table.concat(ids,' ')==want,'by itself: '..n..' '..t[1]..': '..table.concat(ids,' '))
     local a,b=COMBAT.explain(st,t) assert(a and b and a~='') end end end
  assert(n_>=25,'strings '..n_) print('strings',n_)
  ready('King') tap(SQ,40) step(250) tap(TR,40) step(700) assert(ids[2]=='launcher' and has(theirs,'Front_Float'),'the launcher stays '..table.concat(ids,' '))
  ready('Paul Phoenix') ST[17]=-1 step(60) tap(SQ,40) ST[17]=0 step(700) assert(ids[1]=='sweep',tostring(ids[1])) end
 -- enemies: repeating an opener gets it dodged, variety doesn't as much; an unblockable never; they answer, and that can be guarded and parried; their own moves come back
 -- what is Kazuya's stays Kazuya's
 do local rows={} for _,st in ipairs(COMBAT.STYLES) do local kz=st.name=='Mishima (Kazuya)' assert((st.step==200)==kz,st.name) local fc=st.name=='Captain Falcon' local own=fc or st.name=='Mario' or st.name=='Rock Lee' assert((st.air~=nil)==(kz or own) and (st.run~=nil)==own and (st.jumpkick~=nil)==own,st.name) if st.special and not own then for _,i in ipairs({'upair','fair','dive','throw','jumpkick','jumpin'}) do assert(not st.special[i],st.name..i) end end
   for _,d in pairs(st.dir or {}) do if d.glow or d.through or d.delay then assert(kz,st.name) end end
   if st.light then local l=false for _,t in ipairs(COMBAT.list(st)) do if t[1]=='Electric loop' then l=true end end assert(l==kz,'guide '..st.name) end
   if st.special and st.special.ten1 then local t='' for i=1,9 do t=t..st.special['ten'..i][2] end t=t..st.special.ten10[2] assert(not rows[t],'same 10-hit combo: '..st.name) rows[t]=true end end end
 for _,n in ipairs({'Jin Kazama','Heihachi Mishima'}) do ready(n) local function ew() ST[17]=1 step(33) ST[17]=0 step(33) tap(CI,40) end ew() for j=1,20 do step(33) if table.getn(ids)>=1 then break end end ew() step(900) assert(ids[1]=='electric' and ids[2]=='air3',n..' has one electric: '..table.concat(ids,' ')) end
 for _,n in ipairs({'Jin Kazama','Heihachi Mishima','Paul Phoenix','King','Brawler'}) do ready(n) ST[17]=-1 step(60) tap(TR) ST[17]=0 step(200) assert(sfind(last(),'UpperCut',1,true),n..' back + Triangle: '..last()) end
 -- one electric after another: three more in the air at most, and only in time
 ready('Mishima (Kazuya)') local function ewgf() ST[17]=1 step(33) ST[17]=0 step(33) tap(CI,40) end ewgf() for i=1,5 do for j=1,20 do step(33) if table.getn(ids)>=i then break end end ewgf() end step(900) local k=0 for _,i in ipairs(ids) do if i=='electric' then k=k+1 end end assert(ids[4]=='electric' and ids[5]=='air3','electrics '..k..' '..table.concat(ids,' ')) print('loop',hurt,table.concat(ids,' '))
 ready('Mishima (Kazuya)') COMBAT.play({'electric','electric','electric','electric','air1','air2','air3'}) step(7000) assert(table.concat(ids,' ')=='electric electric electric electric air1 air2 air3',table.concat(ids,' '))
 -- Captain Falcon: the ladder, the knee in time and too late, down throw, stomp, his dash
 local F_='Captain Falcon' local function wait(n) for j=1,60 do if table.getn(ids)>=n then return end step(33) end end
 ready(F_) ST[16]=1 step(60) tap(CI,40) ST[16]=0 wait(1) assert(ids[1]=='wind',ids[1]) for i=2,4 do tap(SQ,40) wait(i) end tap(TR,40) wait(5) assert(table.concat(ids,' ')=='wind upair upair upair fair',table.concat(ids,' ')) print('ladder',hurt)
 ready(F_) ST[16]=1 step(60) tap(CI,40) ST[16]=0 wait(1) step(600) tap(TR,40) wait(2) assert(ids[2]=='weak','too late: '..table.concat(ids,' '))
 ready(F_) PAD[RB]=true step(60) tap(SQ,40) PAD[RB]=nil wait(1) tap(SQ,40) wait(2) tap(TR,40) wait(3) assert(table.concat(ids,' ')=='throw upair fair',table.concat(ids,' '))
 ready(F_) tap(XX,40) step(100) tap(TR,40) wait(1) tap(TR,40) wait(2) assert(table.concat(ids,' ')=='jumpkick fair',table.concat(ids,' ')) step(1500) assert(W.z==FLOOR)
 ready(F_) ST[16]=1 step(60) tap(CI,40) ST[16]=0 wait(1) for i=2,7 do tap(SQ,40) wait(i) end assert(ids[5]=='upair' and ids[6]~='upair','four at most '..table.concat(ids,' '))
 ready(F_) ST[17]=1 tap(XX,40) ST[17]=0 step(100) tap(SQ,40) wait(1) tap(SQ,40) wait(2) step(60) tap(TR,40) wait(3) assert(table.concat(ids,' ')=='jumpin upair fair',table.concat(ids,' ')) step(1500)
 for _,t in ipairs(COMBAT.list(COMBAT.find(F_))) do local a,b=COMBAT.explain(COMBAT.find(F_),t) assert(a and b) if t[1]=='Up air ladder' or t[1]=='Neutral air to knee' or t[1]=='Down throw to knee' or t[1]=='Stomp to knee' then ready(F_) local want={} for i=2,table.getn(t) do want[i-1]=t[i] end COMBAT.play(want) step(6000) assert(table.concat(ids,' ')==table.concat(want,' '),t[1]..': '..table.concat(ids,' ')) print(t[1],a,hurt) end end
 ready(F_) COP.x=W.x+6 dash() step(550) assert(COP.x-W.x<1.6,'farther '..COP.x-W.x) tap(SQ) step(500) assert(has(mine,'RunShoulder'),last())
 for _,n in ipairs({'Mario','Brawler','Ryu'}) do ready(n) PAD[RB]=true step(60) tap(SQ,40) PAD[RB]=nil step(900) assert(has(theirs,'KNOCKDOWN') and not has(theirs,'Float'),n..' throws as before') end
 TRAIN.landed=oldL PedGetFaction=function(p) return 5 end local oldR=math.random
 local function dodged(list,mode) BM.S.foes=mode ready('Brawler') local n=0 for i=1,40 do fresh() W.hp=200 for _,x in ipairs({list[math.mod(i,table.getn(list))+1]}) do ST[16],ST[17]=x[1],x[2] step(50) tap(x[3]) ST[16],ST[17]=0,0 step(500) end if has(theirs,'Evade/Back') then n=n+1 end end return n end
 local same=dodged({{0,0,TR}},'Normal') local mix=dodged({{0,0,TR},{1,0,SQ},{0,1,TR},{0,-1,TR},{1,0,TR}},'Normal') local hard=dodged({{0,0,TR}},'Hard') print('dodged of 40: same',same,'mixed',mix,'hard',hard) assert(same>mix and hard>=same and mix<10) assert(dodged({{0,0,TR}},'Off')==0)
 BM.S.foes='Hard' ready('Mishima (Kazuya)') for i=1,8 do fresh() W.hp=200 ST[17]=-1 step(60) tap(TR) ST[17]=0 step(1500) assert(not has(theirs,'Defense/Evade'),'unblockable is not dodged') end
 ready('Brawler') local n=0 for i=1,60 do step(300) W.hp=200 end for _,x in ipairs(theirs) do if sfind(x,'BoxingPlayer',1,true) then n=n+1 end end assert(n>=4,'preppies box '..n) assert(has(theirs,'/Global/G_Melee_A'),'his own moves come back')
 local function incoming() fresh() for i=1,600 do step(33) if theirs[1] and sfind(theirs[table.getn(theirs)],'BoxingPlayer',1,true) then return end end error('nobody attacks') end
 local oldE,exp=STREET.expect,0 STREET.expect=function(p,t) exp=exp+1 oldE(p,t) end incoming() step(500) assert(exp>0)
 local ok=false for i=1,12 do theirs={} exp=0 for j=1,600 do step(33) if exp>0 then break end end PAD[RB]=true step(100) PAD[RB]=nil if has(theirs,'Breaker') then ok=true break end step(300) end assert(ok,'parry one of theirs') STREET.expect=oldE
 W.mission=true fresh() step(6000) assert(not theirs[1],'not in missions') W.mission=false BM.S.foes='Off' PedIsValid=oldV PedGetFaction=fac PedGetPosXYZ,PedIsInCombat=oldPos,oldIn math.random=oldR FIGHT.choose(1) print('tekken ok')
 LOCK.release() BM.S.lk_auto='When I attack' BM.S.camera='Fight club' for k,v in pairs(old) do _G[k]=v end for _,k in ipairs({'CameraSetXYZ','CameraReturnToPlayer'}) do _G[k]=old[k] end BM.S.tri=true FIGHTING=false quiet() COMBAT.release() run(3000) print('fighter ok') end
-- replay, pins, races, drifting, photo mode, combo maker
do local oldG,oldV,oldH=VehicleGetModelId,VehicleGetPosXYZ,PedGetHeading VehicleGetPosXYZ=function() return CAR.x,CAR.y,CAR.z end CARS_NEAR={50} VehicleGetModelId=function() return W.model or 295 end
 local oldMoney,oldMult=W.money,BM.S.money BM.S.money=1 W.money=100000 local function note(s) for _,n in ipairs(NOTES) do if sfind(n.s,s,1,true) then return n.s end end end
 -- going steady: as on the PC. Not before they are good friends, one at a time, and it can end
 local function who(n) go('FRIENDS',n) end LIFE.set(100,0) who('Zoe') LIFE.set(208,60) at('Ask to go steady') press(X) assert(note('get to know each other') and LIFE.get(106,0)==0)
 LIFE.set(208,80) local x0=LIFE.get(100,0) press(X) assert(LIFE.get(106,0)==3 and note('You and Zoe are going steady')) assert(LIFE.get(100,0)-x0==220,LIFE.get(100,0)-x0) run(2500) assert(KEPT[106]=='3')
 who('Lola') LIFE.set(216,75) at('Ask to go steady') press(X) assert(LIFE.get(106,0)==5 and LIFE.get(208,0)==50) who('Lola') at('Break up') press(X) assert(LIFE.get(106,0)==0 and LIFE.get(216,0)==85,'still friends') at('Ask to go steady')
 -- together: what is in there, the club as a team, staying with him, a day out, the race
 do local oV,oM,oA,oH,oC=PedIsValid,PedIsModel,PedGetPedToTypeAttitude,PedGetHealth,PedIsInCombat PedIsModel=function(p,m) return p==5 and m==48 end PedIsValid=function(p) return p==5 or p==0 end PedGetHealth=function() return EHP end PedGetPedToTypeAttitude=function() return 4 end
  who('Zoe') LIFE.set(208,80) at('Ask to go steady') press(X) assert(LIFE.get(208,0)==100 and SOCIAL.like(SOCIAL.PEOPLE[3])==100) SOCIAL.change(SOCIAL.PEOPLE[3],-50) assert(SOCIAL.like(SOCIAL.PEOPLE[3])==100,'nothing changes that') shut() FIGHTING=false EHP=100 W.hp=200
  W.car=false W.x,W.y,W.z=270,-110,6.4 COP.x,COP.y,COP.z=W.x+1,W.y,W.z run(1500) assert(STREET.partner==5 and STREET.mine(5)) assert(note('') and LIFE.get(208+1,0)~=0)
  local function tog(l) who('Zoe') at('Together') press(X) assert(sfind(SCREEN,'TOGETHER',1,true),SCREEN) at(l) press(X) end
  tog('Stay with me') run(1200) assert(SOCIAL.outing() and SOCIAL.outing().mode=='stay' and SOCIAL.outing().ped==5) run(950000) assert(SOCIAL.outing(),'as long as he likes') who('Zoe') at('Together') press(X) at('Say goodbye') press(X) assert(not SOCIAL.outing() and SOCIAL.like(SOCIAL.PEOPLE[3])==100) shut()
  tog('A day out') run(1200) local o=SOCIAL.outing() assert(o and o.mode=='day' and table.getn(o.more)==2) local x0,stops=LIFE.get(100,0),0 while SOCIAL.outing() and stops<9 do local l=SOCIAL.outing().place W.x,W.y,W.z=l[2],l[3],l[4] COP.x,COP.y,COP.z=W.x+1,W.y,W.z run(5600) stops=stops+1 end assert(stops==3 and LIFE.get(100,0)-x0>=275,stops..' '..LIFE.get(100,0)-x0) tog('A day out') run(1200) assert(not SOCIAL.outing() and note('Tomorrow'),'once a day') shut()
  W.x,W.y=270,-110 PedMoveToXYZ=function() end tog('Race me there') run(1200) o=SOCIAL.outing() assert(o and o.mode=='race') run(4000) assert(SOCIAL.outing() and note('GO!')) W.x,W.y,W.z=o.place[2],o.place[3],o.place[4] run(1100) assert(not SOCIAL.outing() and note('You won the race'))
  W.x,W.y,W.z=270,-110,6.4 LOG={} local w0=LIFE.stat('wins') tog('Fight club as a team') run(1200) assert(W.area==54 and BM.busy) run(4500) has(table.concat(LOG,' | '),'ped 48') assert(STREET.partner==5 or STREET.partner) EHP=0 run(7000) assert(W.area==0 and not BM.busy and LIFE.stat('wins')==w0+1 and STREET.partner==nil or EHP==0) EHP=50
  who('Zoe') at('Break up') press(X) assert(LIFE.get(106,0)==0 and LIFE.get(208,0)==85) shut() run(900) assert(not STREET.partner) PedIsValid,PedIsModel,PedGetPedToTypeAttitude,PedGetHealth,PedIsInCombat=oV,oM,oA,oH,oC print('together ok') end
 -- Mokujin: rounds, the bars, another fighter, and back to the practice
 do local oT=STREET.treeOf STREET.treeOf=function() return 'G_Melee_A' end W.hp=200 EHP=100 go('FIGHT','Mokujin practice') run(2600) assert(W.area==54 and TRAIN.on() and MOKUJIN.on() and sfind(FIGHTS.I.s,'MOKUJIN: '..MOKUJIN.who(),1,true),FIGHTS.I.s) assert(sfind(FIGHTS.F.s,'|MOKUJIN',1,true) and sfind(FIGHTS.Y.s,'Fights like',1,true))
  local a=MOKUJIN.who() press(R) assert(MOKUJIN.who()~=a) run(3000) assert(MOKUJIN.fighting()) EHP=10 run(300) assert(sfind(FIGHTS.Y.s,'K.O.',1,true)) run(5000) local w,l,n=MOKUJIN.score() assert(w==1 and l==0 and n==3,w..l..n) open() at('Combo practice') press(X) run(600) assert(TRAIN.on() and not MOKUJIN.on() and sfind(FIGHTS.I.s,'FREE',1,true))
  open() at('Mokujin practice') press(X) run(600) assert(MOKUJIN.on()) STREET.treeOf=function() end run(1) open() at('Leave') press(X) run(3000) assert(W.area==0 and not TRAIN.on() and not MOKUJIN.on())
  LOG={} go('FIGHT','Mokujin practice') run(9500) has(table.concat(LOG,' | '),'ped 99','ped 85') assert(MOKUJIN.on()) open() at('Leave') press(X) run(3000) assert(W.area==0) STREET.treeOf=oT print('mokujin practice ok') end
 for _,n in ipairs({'Petey','Russell','Algie','Casey','Norton','Omar'}) do who(n) for i=1,12 do assert(not sfind(SCREEN,'go steady',1,true),n) press(D) end end shut() print('steady ok')
 -- replay: only finished missions, asks first, starts the right one
 local started ForceStartMission=function(c) started=c W.mission=true end DONE['1_03'],DONE['5_B']=true,true
 go('JOBS','Replay missions') assert(val('Chapter 1')=='1 of 13' and val('Chapter 5')=='1 of 9' and val('Finale')=='0 of 3',SCREEN) at('Chapter 1') press(X) assert(sfind(SCREEN,'The Setup',1,true) and not sfind(SCREEN,'Save Algie',1,true),SCREEN)
 press(X) assert(not started and note('Have you saved your game?')) press(X) run(900) assert(started=='1_03' and not UI.open) W.mission=false run(500) assert(LIFE.stat('replays')==1)
 started=nil ForceStartMission=function() end go('JOBS','Replay missions','Chapter 5') press(X) press(X) run(16000) assert(note('did not start'),'a mission that does not start says so')
 ForceStartMission=nil go('JOBS','Replay missions','Chapter 5') press(X) assert(note("can't do that")) shut()
 for _,c in ipairs(REPLAY.CHAPTERS) do assert(math.mod(table.getn(c[2]),2)==0) for i=1,table.getn(c[2]),2 do assert(rfind(c[2][i],'^[1-6]_%w+$') and slen(c[2][i+1])>3) end end print('replay ok')
 -- pins: kept by the plugin, travelled to, shown on the map, eight at the most
 W.x,W.y,W.z,W.area=566,-100,6,0 go('MAP','My pins','Pin this spot') assert(note('Pinned: 1. Near Town Square')) run(3000) assert(KEPT[500]=='1' and KEPT[501]=='5660' and KEPT[502]=='-1000' and KEPT[504]=='0',tostring(KEPT[501]))
 W.x,W.y,W.z,W.area=-500.5,310,31,14 press(X) press(O) press(X) assert(sfind(SCREEN,'2. Indoors',1,true),SCREEN) W.x,W.y,W.area=0,0,0 at('2. Indoors') press(X) assert(not sfind(SCREEN,'Show the way',1,true)) press(X) run(2500) assert(W.area==14 and math.abs(W.x+500.5)<.1) W.area=0
 go('MAP','My pins','1. Near Town Square','Show the way') assert(BM.goalName()=='1. Near Town Square') press(X) at('Remove it') press(X) assert(sfind(SCREEN,'Removed',1,true)) shut() BM.goal()
 go('MAP','My pins') for i=1,9 do press(X) end assert(note('Eight pins')) shut() run(6000) for i=1,8 do LIFE.set(495+5*i,0) end print('pins ok')
 -- a race: to the start, through every gate, record, medal and prize; a second, slower one keeps the record
 local by={} for _,g in ipairs(BMDATA[1]) do for _,l in ipairs(g.list) do by[l[1]]=l end end
 for _,c in ipairs(RACE.COURSES) do for i,n in ipairs(c[2]) do assert(by[n],'no such place: '..n) if i>1 then local a,b=by[n],by[c[2][i-1]] assert((a[2]-b[2])^2+(a[3]-b[3])^2>1600,'gates too close: '..n) end end end
 local course=RACE.COURSES[2] local function to(n) local l=by[n] CAR.x,CAR.y=l[2]+3,l[3] W.x,W.y=CAR.x,CAR.y end
 local function drive(ms) for i,n in ipairs(course[2]) do assert(RACE.on(),'ended early') assert(BM.goalName()=='Race: '..n,tostring(BM.goalName())) if i>1 then run(ms) end to(n) run(200) end end
 W.car=50 W.model=295 CAR.x,CAR.y=0,0 W.money=100000 go('JOBS','Races and drifting',course[1]) assert(RACE.on() and not UI.open) local xp=LIFE.get(100,0)
 drive(5000) assert(not RACE.on() and not BM.goalName()) local rec=LIFE.get(559+4,0) assert(rec>15000 and rec<16500,rec) assert(note('GOLD!') and W.money==100000+11500,W.money) assert(LIFE.stat('races')==1 and LIFE.get(100,0)>xp) assert(FIGHTS.I and sfind(FIGHTS.I.s,'3 / 3',1,true) or sfind(FIGHTS.I.s,'2 / 3',1,true),FIGHTS.I.s)
 run(3000) CAR.x,CAR.y=0,0 go('JOBS','Races and drifting') assert(sfind(val(course[1]),'car 0:15',1,true),val(course[1])) at(course[1]) press(X) drive(9000) assert(LIFE.get(563,0)==rec and W.money==111500,'no prize twice')
 -- on a bike it is another record; out of the saddle for too long, a mission, giving up: all of them end it
 W.model=273 CAR.x,CAR.y=0,0 go('JOBS','Races and drifting',course[1]) drive(60000) assert(LIFE.get(562,0)>150000 and LIFE.get(563,0)==rec)
 local function start() CAR.x,CAR.y=0,0 W.car=50 go('JOBS','Races and drifting',course[1]) to(course[2][1]) run(300) assert(RACE.on()) end
 start() W.car=false run(9000) assert(RACE.on()) run(5000) assert(not RACE.on() and note('You left your vehicle')) start() W.mission=true run(300) assert(not RACE.on() and not BM.goalName()) W.mission=false
 start() go('JOBS','Races and drifting','Give up the race') assert(not RACE.on()) start() go('JOBS','Courier job') assert(note('Finish the race first')) shut() RACE.stop() start() W.area=14 run(300) assert(not RACE.on()) W.area=0
 print('races ok')
 -- drifting: sideways counts, straight on does not, a wall takes it all. H is where the car points
 PedGetHeading=function() return H end local function move(ms,v,a) local e=T+ms while T<e do W.x,W.y=CAR.x,CAR.y local dt=34 CAR.x,CAR.y=CAR.x-math.sin(H+a)*v*dt/1000,CAR.y+math.cos(H+a)*v*dt/1000 run(30) end end
 W.model=295 W.car=50 CAR.x,CAR.y=0,0 W.x,W.y=0,0 run(3000) FIGHTS.I=nil LIFE.set(140,0) local was=LIFE.stat('drift') assert(was==0) move(3000,15,0) assert(not FIGHTS.I,'straight on is no drift') move(2000,15,.7) assert(FIGHTS.I,"no drift shown v="..tostring(STREET.speed)) assert(sfind(FIGHTS.I.s,'Drift',1,true)) move(1600,15,0) local d=LIFE.stat('drift') assert(d>400 and d<900,'drift '..d..' before '..was)
 move(2000,15,-.7) run(1) move(400,0,0) move(1500,15,0) assert(LIFE.stat('drift')==d and note('Crashed'),'a crash') FIGHTS.I=nil move(1500,10,math.pi) assert(not FIGHTS.I,'backwards is no drift')
 W.model=273 FIGHTS.I=nil move(1500,15,.7) assert(not FIGHTS.I,'a bike does not drift') W.model=295 BM.S.drift=false move(1500,15,.7) assert(not FIGHTS.I,'switched off') BM.S.drift=true
 move(2000,15,0) go('JOBS','Races and drifting','Drift run') assert(RACE.on()) for i=1,14 do move(3000,15,.7) move(1400,15,0) end assert(not RACE.on()) assert(LIFE.get(599,0)>3000,LIFE.get(599,0)) print('drift ok',LIFE.get(599,0)) W.car=false
 PedGetHeading=oldH
 -- photo mode: the camera moves, the clock comes back, a blow ends it
 local cam,fov,back CameraSetXYZ=function(x,y,z,a,b,c) assert(c) cam={x,y,z,a,b,c} end CameraSetFOV=function(f) fov=f end CameraReturnToPlayer=function() back=true end
 local oldS=GetStickValue local stk={} GetStickValue=function(b,p) return stk[b] or oldS(b,p) end
 W.x,W.y,W.z,W.h,W.hp=270,-110,6.4,10,200 go('CAMERA','Photo mode') run(300) assert(PHOTO.on() and cam and W.ctl==0 and not UI.open) assert(math.abs(cam[1]-270)<.01 and math.abs(cam[2]+107)<.01 and cam[5]<cam[2],'in front of him, looking back')
 local y0=cam[2] stk[17]=1 run(500) stk[17]=nil assert(cam[2]<y0-1,'forwards') local x0=cam[1] stk[16]=-1 run(500) stk[16]=nil assert(math.abs(cam[1]-x0)>1) stk[17]=-1 run(20000) stk[17]=nil assert((cam[1]-270)^2+(cam[2]+110)^2<=401,'stays near him')
 PAD[12]=true run(5000) PAD[12]=nil assert(fov==20) press(U) assert(W.h==11) press(R) FIGHTS.I=nil run(400) assert(FIGHTS.I) press(6) FIGHTS.I=nil run(600) assert(not FIGHTS.I,'a clean picture') PAD[D]=true run(1500) PAD[D]=nil assert(not UI.open)
 press(O) assert(not PHOTO.on() and back and W.ctl==1 and W.h==10,'all as before '..W.h) go('CAMERA','Photo mode') run(200) W.hp=150 run(100) assert(not PHOTO.on() and W.ctl==1,'hurt') W.hp=200
 go('CAMERA','Photo mode') run(200) local ld=AreaIsLoading AreaIsLoading=function() return true end run(100) assert(not PHOTO.on()) AreaIsLoading=ld run(100) CameraSetXYZ=nil go('CAMERA','Photo mode') assert(note("can't do that") and not PHOTO.on()) shut() GetStickValue=oldS print('photo ok')
 -- the combo maker: changes are kept, come back, and are what Jimmy does
 local mine,at_=COMBAT.find('My style') assert(at_==15) go('FIGHT','Make your own style') assert(val('1st hit')=='Left jab') at('1st hit') press(LF) assert(val('1st hit')=='Windmill','no fireball for a tap: '..val('1st hit')) press(R) press(R) assert(val('1st hit')=='Right jab') assert(mine.light[1][2]==COMBAT.MOVES[2][2][2])
 at('Flick, then tap') for i=1,7 do press(LF) end assert(val('Flick, then tap')=='Fireball',val('Flick, then tap')) assert(mine.special.wind.shot and mine.special.wind.act=='fall') at('Back + tap') press(R) press(R) assert(mine.special.sweep.name=='Axe handle 2' or mine.special.sweep.name=='Axe handle',mine.special.sweep.name)
 local names={} for _,n in ipairs(COMBAT.picks(mine)) do assert(not names[n],'twice in the list: '..n) names[n]=true end
 at('Fight with My style') press(X) shut() run(3000) assert(FIGHT.style()==mine and KEPT[600]=='2' and KEPT[20]==tostring(at_*100),tostring(KEPT[20]))
 go('FIGHT','Make your own combo') local function set(i,what) at('Step '..i) for k=1,20 do if val('Step '..i)==what then return end press(R) end error('no '..what) end
 set(1,'1st hit') set(2,'Launcher') set(3,'Heavy move') set(4,'2nd hit') set(5,'3rd hit') set(6,'Stunner') local own=COMBAT.own(mine) assert(table.concat(own,' ')=='My combo L1 launcher air1 air2 air3 stunner',table.concat(own,' '))
 at('Make it my one-button combo') press(X) shut() run(3000) assert(BM.S.combo=='My combo' and BM.S.auto=='One press') assert(KEPT[610]=='2' and KEPT[611]=='6')
 for _,st in ipairs(COMBAT.STYLES) do local l=COMBAT.list(st) if st.light then assert(l[table.getn(l)][1]=='My combo') for _,c in ipairs(l) do COMBAT.explain(st,c) for i=2,table.getn(c) do COMBAT.how(st,c[i]) end end else assert(not l[1]) end end
 -- another start of the game: the same style, the same combo
 COMBAT.custom({1,2,5,6,7,11,9,8,10,3}) COMBAT.mine=nil UI.loaded=false BM.S.combo='Best' run(3000) assert(mine.special.wind.shot and COMBAT.own(mine) and BM.S.combo=='My combo' and FIGHT.style()==mine,'comes back: '..BM.S.combo)
 go('FIGHT','Make your own combo','Clear') assert(not COMBAT.own(mine)) shut() go('FIGHT','Make your own style','Start over') assert(mine.special.wind.act=='launch') shut() BM.S.auto='Off' BM.S.combo='Best' FIGHT.choose(1) run(3000) print('maker ok')
 VehicleGetModelId,VehicleGetPosXYZ=oldG,oldV W.money,BM.S.money=oldMoney,oldMult W.model=nil CAR.x,CAR.y=W.x+3,W.y end
quiet() CARS_NEAR=nil
-- every page, every entry runs
-- the phone: a short press of Up, its own tabs, messages, calls
do quiet() shut() W.x,W.y=270,-110 LIFE.set(106,0) LIFE.set(101,LIFE.get(101,1)+1) for n=200,260,4 do LIFE.set(n,5) end run(16000)
 local function note(s) for _,n in ipairs(NOTES) do if sfind(n.s,s,1,true) then return n.s end end end
 local function tapU() PAD[U]=true run(100) PAD[U]=nil run(200) end local function tapD() PAD[D]=true run(100) PAD[D]=nil run(200) end
 local function line(w) return FIGHTS.I and T-FIGHTS.I.t<400 and sfind(FIGHTS.I.s,w,1,true) end
 local function need(w) assert(line(w),'no "'..w..'": '..(FIGHTS.I and FIGHTS.I.s or '-')) end
 local function phone(i) if UI.open then shut() end tapU() assert(UI.open and UI.TABS==PHONE.TABS and W.ctl==0,'phone') for k=1,9 do if M.shown.tab==i-1 then return end press(12) end error('tab') end
 local function msgs() local n=0 for i=620,639 do if LIFE.get(i,0)>0 then n=n+1 end end return n end
 BM.S.calls='Off' tapU() assert(UI.open and UI.TABS==PHONE.TABS) shut() assert(W.ctl==1)
 PAD[U]=true run(500) PAD[U]=nil run(200) assert(not UI.open,'held: not the phone') W.mission=true tapU() assert(not UI.open,'mission') W.mission=false W.area=14 tapU() assert(UI.open and UI.TABS==PHONE.TABS,'indoors') shut()
 local sh=shared for _,k in ipairs({'playerShopping','PlayerInClothingManager'}) do shared={[k]=true} tapU() assert(not UI.open,k) W.area=0 tapU() assert(UI.open,'left over: '..k) shut() W.area=14 end shared=sh
 local pl=PedIsPlaying PedIsPlaying=function(p,n) return p==0 and n=='/Global/Ambient/MissionSpec/Clothing' end tapU() assert(not UI.open,'clothes') PedIsPlaying=pl
 local mg=MinigameIsActive MinigameIsActive=function() return true end tapU() assert(not UI.open,'class') MinigameIsActive=mg tapU() assert(UI.open) shut() W.area=0
 PAD[10]=true tapU() PAD[10]=nil run(200) assert(not UI.open,'aiming') run(500)
 go('SETTINGS') assert(UI.TABS~=PHONE.TABS) for i=1,9 do if M.shown.tab==0 then break end press(12) end at('Contacts') press(X) assert(UI.open and UI.TABS==PHONE.TABS) shut() go('MAP') shut()
 for i=620,639 do LIFE.set(i,0) end phone(1) assert(sfind(SCREEN,'No messages',1,true)) phone(2) at('Zoe') press(X) at('Write a message') press(X) assert(note('Message sent')) press(X) assert(note("hasn't answered")) shut()
 run(8000) assert(msgs()==2 and math.mod(LIFE.get(621,0),10)==2 and math.floor(LIFE.get(620,0)/1000)==3 and LIFE.get(208,0)>=7,LIFE.get(620,0)) phone(1) assert(sfind(SCREEN,'Zoe: new',1,true),SCREEN) press(X) assert(math.mod(LIFE.get(620,0),10)==0) at('Delete') press(X) assert(msgs()==1 and sfind(SCREEN,'To Zoe',1,true),SCREEN) at('To Zoe') press(X) at('Delete') press(X) assert(msgs()==0 and sfind(SCREEN,'No messages',1,true),SCREEN) shut()
 for i=1,14 do PHONE.receive(i,1) end assert(msgs()==14 and LIFE.get(620,0)==14011 and LIFE.get(633,0)==1011) run(6000) assert(KEPT[620]=='14011','kept') phone(1) for i=1,12 do press(D) end at('Delete all') press(X) assert(msgs()==0) shut()
 -- Jimmy calls: a stranger, then somebody who says yes to meeting, once a day
 LIFE.set(204,5) phone(2) at('Russell') press(X) at('Call') press(X) assert(not UI.open and PHONE.busy() and W.ctl==1) run(500) need('Calling') run(2600) need('Who gave you') run(9000) assert(not PHONE.busy())
 LIFE.set(200,50) phone(2) at('Petey') press(X) at('Call') press(X) run(3000) tapU() run(300) tapU() run(300) need('Meet at the Comic Shop') tapU() run(1500) assert(BM.goalName()=='Comic Shop with Petey',tostring(BM.goalName())) W.x,W.y=517,-56 COP.x,COP.y=516,-55 run(6000) assert(not BM.goalName())
 W.x,W.y=270,-110 phone(2) at('Petey') press(X) at('Call') press(X) run(3000) need('already today') run(5000) assert(not PHONE.busy())
 -- calls that come in, every kind, with every answer
 BM.S.calls='Often' local seen={} LIFE.set(103,0)
 for i=1,60 do W.mission=true run(1000) quiet() W.x,W.y=270,-110 for k=620,639 do LIFE.set(k,0) end run(16000) if not PHONE.busy() then phone(8) at('Ring me now') press(X) run(2000) end
  local how=math.mod(i,3) if PHONE.busy() then need('is calling') local _,_,who=sfind(FIGHTS.I.s,'^(.-) is calling') seen[who]=(seen[who] or 0)+1 assert(not UI.open)
   if how==0 then run(16000) assert(not PHONE.busy(),'rings for ever') if who~='Unknown number' then assert(msgs()>=1,'missed '..who..' '..msgs()..' '..LIFE.get(620,0)..' '..LIFE.get(621,0)) end
   elseif how==1 then tapD() assert(not PHONE.busy() and not UI.open)
   else tapU() for k=1,4 do if line('D-pad Up: yes') or not PHONE.busy() then break end run(4000) end
    if PHONE.busy() then tapU() run(1500) assert(not PHONE.busy()) if who=='Courier office' then assert(sfind(BM.goalName() or '','Delivery',1,true)) JOBS.start() assert(not JOBS.label())
      elseif who=='Fight club' then assert(BM.busy) run(4500) EHP=0 run(9000) assert(not BM.busy) EHP=50 LIFE.set(103,0) end end end
  else seen.text=(seen.text or 0)+1 end shut() end
 for w,n in pairs(seen) do print('phone',w,n) end assert(seen['Courier office'] and seen['Fight club'] and seen.Petey and seen.text)
 -- a mission, or the menu, ends a call; an invitation can be accepted from the inbox
 W.mission=true run(1000) W.mission=false local r=math.random math.random=function(a,b) if b then return b end return 1 end run(16000) phone(8) at('Ring me now') press(X) run(2000) assert(PHONE.busy()) W.mission=true run(200) assert(not PHONE.busy()) W.mission=false math.random=r
 BM.S.calls='Off' LIFE.set(101,LIFE.get(101,1)+1) run(1000) for i=1,60 do if SOCIAL.invitation() then break end run(30000) end local inv=SOCIAL.invitation() assert(inv) phone(1) press(X) at('Accept') press(X) run(1500) assert(sfind(BM.goalName() or '',' with ',1,true)) W.x=900 W.mission=true run(1500) W.mission=false quiet() W.x,W.y=270,-110 run(500)
 print('phone ok') end
-- the same phone with a plugin that draws it: a home screen, conversations, calls on its own screen, and he walks meanwhile
do quiet() shut() PHONEV='1' PHONE.can=nil CALL=nil BM.S.calls='Off' W.x,W.y=270,-110 for i=620,639 do LIFE.set(i,0) end EHP=50 run(16000) local lock,hp=nil,W.hp
 PlayerLockButtonInputsExcept=function(on,...) lock=on and arg or nil end
 local function tapU() PAD[U]=true run(100) PAD[U]=nil run(200) end local function tapD() PAD[D]=true run(100) PAD[D]=nil run(200) end
 local function home() if UI.open then shut() end tapU() assert(UI.open and UI.hand and M.shown.hand==1 and W.ctl==1 and lock and lock.n==5,'home') end
 local function msgs() local n=0 for i=620,639 do if LIFE.get(i,0)>0 then n=n+1 end end return n end
 local function to(l) for i=1,9 do local w=M.shown.row[M.shown.cur+1] if w.l==l then press(X) return end press(R) end error('no app '..l) end
 W.area=14 home() shut() W.area=0 home() assert(table.getn(M.shown.row)==9 and M.shown.all==9) press(D) assert(M.shown.cur==3) press(D) press(D) assert(M.shown.cur==0) press(U) assert(M.shown.cur==6) press(LF) assert(M.shown.cur==5) press(D) press(R) assert(M.shown.cur==0,M.shown.cur) press(12) press(10) assert(M.shown.hand==1) press(O) assert(not UI.open and not lock and W.ctl==1)
 -- every app, and every page below it, has the number of rows its screen has room for
 local room={9,8,5,6,6} for _,l in ipairs({'Messages','Contacts','Map','Jobs','Garage','Fighting','Camera','Jimmy','Settings'}) do home() to(l) assert(M.shown.hand>1 and table.getn(M.shown.row)<=room[M.shown.hand],l) for i=1,14 do press(D) assert(M.shown.cur<room[M.shown.hand]) end shut() assert(not lock) end
 for i=1,3 do PHONE.receive(i,10) end PHONE.receive(3,11) run(300) home() assert(M.shown.row[1].badge==4 and M.shown.talk[1][2]=='Zoe' and M.shown.talk[1][1]==3) to('Messages') assert(M.shown.hand==4 and table.getn(M.shown.row)==4) local z=M.shown.row[1] assert(z.k=='m' and z.who==3 and z.badge==1 and sfind(z.sub,'homework',1,true))
 press(X) assert(M.shown.hand==3 and M.shown.who==4 and M.shown.title=='Zoe' and table.getn(M.shown.talk)==2 and table.getn(M.shown.row)<=5) assert(math.mod(LIFE.get(620,0),10)==0) LIFE.set(101,LIFE.get(101,1)+1) at('Write back') press(X) assert(table.getn(M.shown.talk)==3 and M.shown.talk[1][1]==1) run(8000) assert(table.getn(M.shown.talk)==4 and M.shown.talk[1][1]==0 and math.mod(LIFE.get(620,0),10)==0,'read at once')
 at('More about') press(X) assert(M.shown.hand==5 and M.shown.who==4 and M.shown.title=='Zoe' and M.shown.side[1]) press(O) at('Delete') press(X) assert(M.shown.hand==4 and msgs()==2) shut()
 -- hit: it goes away. In a car he can't drive with it
 home() W.hp=W.hp-5 run(200) assert(not UI.open and not lock) W.hp=hp W.car=true run(300) tapU() assert(UI.open and W.ctl==0 and not lock) W.car=false run(200) assert(lock and W.ctl==1) shut() assert(W.ctl==1 and not lock)
 -- calls, with the wallpaper that is set
 home() to('Settings') at('Wallpaper') press(X) assert(M.shown.wall==1) shut() LIFE.set(200,50) LIFE.set(101,LIFE.get(101,1)+1) PHONE.call(SOCIAL.PEOPLE[1]) run(500) assert(CALL and CALL.p==2 and CALL.who==1 and CALL.wall==1 and CALL.name=='Petey' and T-CALL.t<300) run(2600) assert(CALL.p==3 and CALL.line~='') tapU() run(300) tapU() run(300) assert(CALL.p==4 and sfind(CALL.line,'Meet at',1,true)) tapD() assert(not CALL and not PHONE.busy())
 BM.S.calls='Often' LIFE.set(103,0) local rang=0 for i=1,12 do run(16000) if not PHONE.busy() then home() to('Settings') at('Ring me now') press(X) run(2000) end if PHONE.busy() then assert(CALL.p==1) rang=rang+1 if i==3 then W.mission=true run(200) assert(not CALL and not PHONE.busy()) W.mission=false else tapD() assert(not CALL) end end if UI.open then shut() end end assert(rang>3)
 -- from the menu's own list, and back to the menu
 BM.S.calls='Off' go('SETTINGS') for i=1,9 do if M.shown.tab==0 then break end press(12) end at('Garage') press(X) assert(UI.hand and M.shown.hand==2 and M.shown.deep==1) shut() open() assert(not UI.hand and W.ctl==0 and not M.shown.hand and not lock) shut()
 math.randomseed(9) for i=1,2500 do if not UI.open and not BM.busy then tapU() end press(math.random(0,9)>7 and O or ({U,D,LF,R,X,X,D,R})[math.random(1,8)]) end quiet() W.hp=hp run(30000) for k=1,20 do if not BM.busy then break end EHP=0 run(9000) end EHP=50 for i=1,9 do if not UI.open then break end press(O) end assert(not UI.open and not lock)
 PHONEV=nil PHONE.can=nil BM.S.calls='Off' print('phone of its own ok',rang) end
-- first person (test/fpv.lua tests the camera itself): R and D-pad Down, weapons with their own view, missions, photo mode, the menu
do quiet() shut() W.wep=-1 W.mission=false run(3000) local cam,ret,faced=nil,0,0 local oldC,oldR,oldF,oldW,oldGS=CameraSetXYZ,CameraReturnToPlayer,PedFaceHeading,PedGetWeapon,GetStickValue
 CameraSetXYZ=function(x,y,z,a,b,c) cam={x,y,z,a,b,c} end CameraReturnToPlayer=function() ret=ret+1 end PedFaceHeading=function(p,d) assert(d>=0 and d<=360) faced=faced+1 end
 local wep,RS=-1,0 PedGetWeapon=function() return wep end GetStickValue=function(b,p) if b==18 then return RS end return oldGS(b,p) end
 run(500) assert(not cam and not FPV.on()) PAD[12]=true run(66) PAD[3]=true run(1500) PAD[3]=nil PAD[12]=nil run(100) assert(FPV.on() and cam and not UI.open,'on, and no menu') assert(math.abs(cam[1]-W.x)<1 and cam[3]>W.z+1)
 run(1000) RS=1 run(600) RS=0 run(1200) assert(faced>0,'he turns along') local a=cam open() assert(UI.open and FPV.on()) local yaw=FPV.yaw() RS=1 run(500) RS=0 assert(FPV.yaw()==yaw,'the menu holds it still') shut()
 wep=303 ret=0 PAD[10]=true run(300) assert(not FPV.on() and ret==1,'the slingshot has its own view') PAD[10]=nil run(600) assert(FPV.on()) wep=-1
 W.mission=true run(200) assert(not FPV.on()) BM.S.fp_mission=true run(200) assert(FPV.on(),'if he wants') BM.S.fp_mission=false W.mission=false run(200) assert(FPV.on())
 W.car=true run(500) assert(FPV.on()) W.car=false run(300)
 run(4000) assert(KEPT[65]==1 or KEPT[65]=='1','kept '..tostring(KEPT[65])) PAD[12]=true PAD[3]=true run(100) PAD[12]=nil PAD[3]=nil run(100) assert(not FPV.on() and not BM.S.fp)
 CameraSetXYZ,CameraReturnToPlayer,PedFaceHeading,PedGetWeapon,GetStickValue=oldC,oldR,oldF,oldW,oldGS run(3000) print('first person ok') end
shut() math.randomseed(5) open() for i=1,9000 do if not UI.open and not BM.busy then for k=1,9 do if UI.open then break end open() end end press(math.random(0,9)>7 and O or ({U,D,LF,R,X,X,D,12,10})[math.random(1,9)]) if math.random(1,40)==1 then W.z=W.z+1 end end
run(3000) assert(not MISSING,MISSING) print('random presses ok') for i=1,14 do print(LOG[i]) end print('MEM KB',gcinfo())
