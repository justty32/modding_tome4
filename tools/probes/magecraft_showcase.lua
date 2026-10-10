-- Scratch-only human visual review. Never include in shipped addon.
-- probe magecraft_showcase actors|chant|field|blast|warning|heat|combat|cleanup
-- Timers run actual talents; paused display renders animations without AI input.
local mode=ARG1 or 'actors'
local lib,a=assert(_G.__magecraft),assert(game.player)
local old=rawget(_G,'__magecraft_showcase')
local function cleanup(f)
 if not f then return end
 f.active=false
 for _,cb in ipairs(f.timers) do if game._timers_cb then game._timers_cb[cb]=nil end end
 lib.caster.interrupt(a,'showcase cleanup')
 if lib.resolver.clearField then lib.resolver.clearField(a) end
 if a.magecraft_field_visual then lib.visuals.removeGround(a.magecraft_field_visual) a.magecraft_field_visual=nil end
 for id in pairs(a.tmp) do local def=a.tempeffect_def[id] if def and def.name and def.name:find('^MAGECRAFT_') then a:removeEffect(id,true,true) end end
 for _,e in ipairs(f.actors) do
  if e.magecraft_blast_marker then lib.visuals.removeGround(e.magecraft_blast_marker) e.magecraft_blast_marker=nil e.magecraft_blast=nil end
  for ps in pairs(e.__particles or {}) do e:removeParticles(ps) end
  if game.level==f.level then game.level.map(e.x,e.y,require('engine.Map').ACTOR,nil) game.level:removeEntity(e) end
 end
 a.magecraft=f.saved.magecraft a.od=f.saved.od a.max_od=f.saved.max_od
 a.energy.value=f.saved.energy a.invulnerable=f.saved.invulnerable
 a.image=f.saved.image a:removeAllMOs()
 if f.saved.zone then game:changeLevel(f.saved.depth,f.saved.zone,{direct_switch=true}) a:move(f.saved.x,f.saved.y,true) end
 game.turn=f.saved.turn
 game.paused=f.saved.paused
 _G.__magecraft_showcase=nil
 print('[PROBE.MAGECRAFT_SHOWCASE] cleanup = PASS')
end
if old then cleanup(old) end
if mode=='cleanup' then return end
assert(({actors=true,chant=true,field=true,warning=true,blast=true,heat=true,combat=true})[mode],'unknown showcase mode')
local f={active=true,timers={},actors={},saved={magecraft=table.clone(a.magecraft or {},true),od=a.od,max_od=a.max_od,energy=a.energy.value,invulnerable=a.invulnerable,image=a.image,zone=game.zone.short_name,depth=game.level.level,turn=game.turn,x=a.x,y=a.y,paused=game.paused}}
_G.__magecraft_showcase=f
local ok,err=xpcall(function()
 game:changeLevel(1,'magecraft+academy',{direct_switch=true}) f.level=game.level
 a:move(13,9,true) a.invulnerable=1
 if not a.image then a.image='shockbolt/npc/humanoid_shalore_elven_mage.png' a:removeAllMOs() end
 lib.state.open(a,{rng=function(lo,hi) return hi end})
 local p=lib.progression.ensure(a)
 p.elements={fire=true,water=true,earth=true,air=true,ether=true,imaginary=true}
 p.systems={interference=true,reinforcement=true,projection=true,familiar=true,ward=true,transmutation=true}
 p.max_verses=4 p.completed.contracts=true p.materials={essence=100,core=10,catalyst=10,gem=10}
 if not a:knowTalent(a.T_MAGECRAFT_SIGIL_1) then a:learnTalent(a.T_MAGECRAFT_SIGIL_1,true,1) end
 a.magecraft.od_bonus=500 lib.state.refill(a)
 local Map,Actor=require 'engine.Map',require 'mod.class.Actor'
 for x=0,game.level.map.w-1 do for y=0,game.level.map.h-1 do game.level.map.remembers(x,y,true) game.level.map.seens(x,y,true) end end
 local function actor(name,image,x,y,hostile)
  assert(fs.exists('/data/gfx/'..image),'missing showcase actor image')
  local e=Actor.new{name=name,image=image,type='humanoid',subtype='human',faction=hostile and 'enemies' or 'players',level=1,life=100000,max_life=100000,combat={dam=1},energy={value=0},no_drops=true,never_act=true}
  e:move(x,y,true) game.level:addEntity(e) f.actors[#f.actors+1]=e
  print(('[PROBE.MAGECRAFT_SHOWCASE] actor=%s x=%d y=%d image=%s'):format(name,x,y,image))
  return e
 end
 local function cast(element,system,verses,target)
  lib.caster.interrupt(a,'showcase next')
  a.magecraft.heat=0 lib.state.refill(a) a.energy.value=game.energy_to_act
  assert(lib.state.setSigil(a,1,{element=element,system=system,verses=verses}))
  local result=a:useTalent(a.T_MAGECRAFT_SIGIL_1,nil,nil,nil,target or a,true,true)
  print(('[PROBE.MAGECRAFT_SHOWCASE] true_useTalent mode=%s recipe=%s/%s/%d result=%s at=%d,%d pending=%s'):format(mode,element,system,verses,tostring(result),a.x,a.y,tostring(a.magecraft.pending~=nil)))
  return result
 end
 local function timer(seconds,fn)
  local cb=function() if f.active and game.level==f.level then local success,message=xpcall(fn,debug.traceback) if not success then f.active=false print('[PROBE.MAGECRAFT_SHOWCASE] TIMER FAIL '..tostring(message)) end end end
  f.timers[#f.timers+1]=cb game:registerTimer(seconds,cb)
 end
 if mode=='actors' then
  for i,d in ipairs(lib.summoning.catalog) do actor(d.name,d.image,5+i*2,7,false) end
  actor('\231\130\142\228\189\191\233\173\148',lib.summoning.familiar_images.ember,11,11,false)
  actor('\233\162\168\228\189\191\233\173\148',lib.summoning.familiar_images.gale,15,11,false)
  print('[PROBE.MAGECRAFT_SHOWCASE] actors = portrait fixtures (not contracts)')
 elseif mode=='chant' then
  local target=actor('\232\169\160\229\148\177\230\184\172\232\169\166\230\168\153\233\157\182','shockbolt/npc/humanoid_orc_orc_elite_berserker.png',17,9,true)
  cast('ether','ward',3)
  for i,element in ipairs{'fire','water','earth','air','ether','imaginary'} do timer(i*4,function() cast(element,'interference',3,target) end) end
  timer(28,function() lib.caster.interrupt(a,'showcase interruption') print('[PROBE.MAGECRAFT_SHOWCASE] interrupted='..tostring(not a.magecraft.pending)) end)
 elseif mode=='field' then
  cast('ether','ward',1)
  timer(8,function() cast('imaginary','ward',1) end)
  timer(16,function() cast('ether','ward',1) end)
 elseif mode=='heat' then
  local warm,severe=lib.formula.heatThresholds(lib.state.profile(a))
  a.magecraft.heat=warm a:setEffect(a.EFF_MAGECRAFT_OVERHEATED,99,{zone='warm'})
  print('[PROBE.MAGECRAFT_SHOWCASE] true_heat_effect warm='..tostring(a:hasEffect(a.EFF_MAGECRAFT_OVERHEATED)~=nil))
  timer(12,function() a.magecraft.heat=severe a:setEffect(a.EFF_MAGECRAFT_OVERHEATED,99,{zone='severe'}) print('[PROBE.MAGECRAFT_SHOWCASE] true_heat_effect severe=PASS') end)
 elseif mode=='warning' or mode=='blast' then
  local enemy=assert(game.zone:makeEntityByName(game.level,'actor','MAGECRAFT_ELEMENTAL'))
  enemy.no_drops=true enemy.never_act=true enemy.ai_target={} enemy:move(17,9,true) game.level:addEntity(enemy) f.actors[#f.actors+1]=enemy
  local function warn()
   enemy.energy.value=game.energy_to_act enemy.talents_cd={}
   local used=enemy:useTalent(enemy.T_MAGECRAFT_ERUPTION,nil,nil,nil,a,true,true)
   print('[PROBE.MAGECRAFT_SHOWCASE] true_enemy_eruption='..tostring(used)..' ground_marker='..tostring(enemy.magecraft_blast_marker~=nil)..' target='..a.x..','..a.y)
  end
  warn()
  for i=1,3 do timer(i*6,function()
   game.turn=game.turn+1 enemy.energy.value=game.energy_to_act
   enemy:act()
   print('[PROBE.MAGECRAFT_SHOWCASE] eruption_act_resolved='..tostring(not enemy.magecraft_blast_marker))
   timer(2,warn)
  end) end
 else
  local target=actor('\232\161\147\229\188\143\230\184\172\232\169\166\230\168\153\233\157\182','shockbolt/npc/humanoid_orc_orc_elite_berserker.png',17,9,true)
  local recipes={{'fire','interference'},{'water','interference'},{'earth','projection'},{'air','projection'},{'ether','interference'},{'imaginary','interference'},{'fire','projection'},{'air','reinforcement'}}
  for i,r in ipairs(recipes) do timer((i-1)*3+6,function()
   target:move(17,9,true)
   local before=target.life
   cast(r[1],r[2],1,target)
   print('[PROBE.MAGECRAFT_SHOWCASE] target_damage='..tostring(before-target.life)..' target='..target.x..','..target.y)
  end) end
 end
 game.paused=true
 print('[PROBE.MAGECRAFT_SHOWCASE] READY mode='..mode..' zone='..game.zone.short_name..' player='..a.x..','..a.y..' fixture=unlocked/refilled cleanup=probe_magecraft_showcase_cleanup')
end,debug.traceback)
if not ok then cleanup(f) error(err) end
