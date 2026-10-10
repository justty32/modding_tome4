-- Scratch only: real actor effect emitters, including engine ZIP serialization.
local lib=assert(_G.__magecraft)
assert(lib.visuals,'visuals helper must be loaded')
local Actor,Grid=require 'mod.class.Actor',require 'mod.class.Grid'
local Map,Level=require 'engine.Map',require 'engine.Level'
local Savefile=require 'engine.Savefile'
local oldlevel,oldwild,previous=game.level,game.zone.wilderness,Savefile:getCurrent()
local passed,failed=0,0
local actors={}
local function ck(name,v) if v then passed=passed+1 else failed=failed+1 end print('[PROBE.MAGECRAFT_EFFECT_VISUALS] '..name..' = '..(v and 'PASS' or 'FAIL')) end
local function count(a) local n=0 for _ in pairs(a.__particles) do n=n+1 end return n end
local function live(a,e)
 if not (e and e.visual and a.__particles[e.visual] and e.visual.ps and e.visual.ps:isAlive()) then return false end
 e.visual.ps:toScreen(180,180,true)
 return true
end
local ok,err=xpcall(function()
 local lev=Level.new(1,Map.new(20,20)) lev.zone=game.zone
 for x=0,19 do for y=0,19 do lev.map(x,y,Map.TERRAIN,Grid.new{name='visual fixture',type='floor',subtype='floor',display='.',color=colors.WHITE}) end end
 game.level,game.zone.wilderness=lev,false
 local function spawn(name,x)
  local a=Actor.new{name=name,type='humanoid',subtype='human',faction='players',level=1,life=5000,max_life=5000,combat={dam=1},energy={value=10000},resists={all=0},no_drops=true}
  a:move(x or 4,4,true) lev:addEntity(a) actors[#actors+1]=a
  lib.state.open(a,{rng=function(lo,hi) return hi end})
  return a
 end
 local a=spawn('magecraft-effects-visual-roundtrip')
 local names={'CHANTING','SCORCHED','SLOWED','MISTED','WARD','REINFORCED','BLADE','HASTE','WEAKENED','SPELLGUARD','PHASE','OVERHEATED'}
 for _,name in ipairs(names) do
  local id=a['EFF_MAGECRAFT_'..name]
  local def=a.tempeffect_def[id]
  local surface=def.image and core.display.loadImage('/data/gfx/'..def.image)
  ck(name..'-icon-upload',surface and surface:glTexture()~=nil)
  if name=='CHANTING' then a.magecraft.pending={recipe={element='water',system='reinforcement',verses=3},remaining=2,slot=1,tx=a.x,ty=a.y,heat=0} end
  local base=count(a)
  a:setEffect(id,4,{power=10,slow=0.15,zone='warm'},true)
  local first=a:hasEffect(id)
  ck(name..'-live-positive-emitter',count(a)>base and live(a,first))
  local particle=first and first.visual
  a:setEffect(id,5,{power=10,slow=0.15,zone='warm'},true)
  ck(name..'-refresh-no-leak',count(a)==base+1 and live(a,a:hasEffect(id)) and not a.__particles[particle] and particle.ps==nil)
  local current=a:hasEffect(id).visual
  a:removeEffect(id)
  ck(name..'-remove-reclaims',count(a)==base and not a.__particles[current] and current.ps==nil)
 end
 a:setEffect(a.EFF_MAGECRAFT_WARD,1,{power=10},true)
 ck('expire-positive-before',count(a)==1 and live(a,a:hasEffect(a.EFF_MAGECRAFT_WARD)))
 a:timedEffects()
 ck('expire-zero-countdown-still-live',a:hasEffect(a.EFF_MAGECRAFT_WARD) and a:hasEffect(a.EFF_MAGECRAFT_WARD).dur==0 and count(a)==1)
 -- ActorTemporaryEffects.lua:89 removes effects that start the tick at dur <= 0.
 a:timedEffects()
 ck('expire-reclaims',not a:hasEffect(a.EFF_MAGECRAFT_WARD) and count(a)==0)
 a:setEffect(a.EFF_MAGECRAFT_WARD,4,{power=10},true)
 local eff=a:hasEffect(a.EFF_MAGECRAFT_WARD)
 ck('save-positive-before',live(a,eff) and count(a)==1)
 savefile_pipe:push('magecraft-visual-roundtrip','entity',a,'engine.Savefile') savefile_pipe:forceWait()
 -- Scratch-only: SavefilePipe.lua:250-265 finishes synchronous waiting before
 -- Game.lua:293-308 removes its registry entry; do not resume a dead coroutine.
 local co=savefile_pipe.co
 if co and game:getCoroutine('savefilepipe')==co and coroutine.status(co)=='dead' and #savefile_pipe.pipe==0 and (not savefile_pipe.waiton or not next(savefile_pipe.waiton)) then
  game:registerCoroutine('savefilepipe',nil)
 end
 local save=Savefile.new('magecraft-visual-roundtrip')
 local loaded=save:loadEntity('magecraft-effects-visual-roundtrip')
 actors[#actors+1]=loaded
 local loaded_eff=loaded:hasEffect(loaded.EFF_MAGECRAFT_WARD)
 if loaded_eff and loaded_eff.visual then loaded_eff.visual:checkDisplay() end
 ck('load-one-emitter-linked-to-effect',loaded~=a and count(loaded)==1 and live(loaded,loaded_eff))
 loaded:removeEffect(loaded.EFF_MAGECRAFT_WARD)
 ck('load-remove-reclaims',count(loaded)==0)
 local oldmap=lev.map
 local nextlevel=Level.new(2,Map.new(20,20)) nextlevel.zone=game.zone
 game.level=nextlevel
 -- Actor-owned particles follow the entity, without adding looping map emitters.
 a.x,a.y=6,6
 nextlevel.map(6,6,Map.ACTOR,a)
 ck('map-change-single-owned-emitter',count(a)==1 and live(a,a:hasEffect(a.EFF_MAGECRAFT_WARD)))
 a:removeEffect(a.EFF_MAGECRAFT_WARD)
 ck('map-change-remove-reclaims',count(a)==0)
 game.level=lev
 local dead=spawn('visual-death-fixture',8)
 dead:setEffect(dead.EFF_MAGECRAFT_SCORCHED,5,{power=1},true)
 dead:setEffect(dead.EFF_MAGECRAFT_HASTE,5,{power=0.1},true)
 ck('death-positive-before',count(dead)==2)
 dead:die()
 ck('death-clears-owned-emitters',dead.dead and count(dead)==0)
 local heat=spawn('visual-heat-fixture',10)
 local warm,severe=lib.formula.heatThresholds(lib.state.profile(heat))
 heat.magecraft.heat=warm+1 heat:actBase()
 ck('warm-indicator-live',live(heat,heat:hasEffect(heat.EFF_MAGECRAFT_OVERHEATED)) and heat:hasEffect(heat.EFF_MAGECRAFT_OVERHEATED).zone=='warm')
 heat.magecraft.heat=severe+1 heat:actBase()
 ck('severe-indicator-replaces',count(heat)==1 and heat:hasEffect(heat.EFF_MAGECRAFT_OVERHEATED).zone=='severe')
 heat.magecraft.heat=0 heat:actBase()
 ck('cooled-indicator-reclaims',not heat:hasEffect(heat.EFF_MAGECRAFT_OVERHEATED) and count(heat)==0)
end,debug.traceback)
for _,a in ipairs(actors) do local ps={} for p in pairs(a.__particles or {}) do ps[#ps+1]=p end for _,p in ipairs(ps) do a:removeParticles(p) end end
game.level,game.zone.wilderness=oldlevel,oldwild Savefile:setCurrent(previous)
if not ok then failed=failed+1 print('[PROBE.MAGECRAFT_EFFECT_VISUALS] exception = FAIL '..tostring(err)) end
print(('[PROBE.MAGECRAFT_EFFECT_VISUALS] SUMMARY passed=%d failed=%d'):format(passed,failed))
assert(failed==0,'magecraft effect visual probe failed')
