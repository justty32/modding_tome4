-- Real native particle/sound/render coverage for 21 recipes and seven noble talents; asynchronous finite-life audit.
local lib=assert(_G.__magecraft,'missing magecraft')
local V=assert(lib.visuals,'visuals not loaded; use fresh scratch')
local S,P,U=lib.state,lib.progression,lib.summoning
local Actor,Map,Level,Grid,Party=require 'mod.class.Actor',require 'engine.Map',require 'engine.Level',require 'mod.class.Grid',require 'mod.class.Party'
assert(not _G.magecraft_visual_probe_running,'visual probe already running')
_G.magecraft_visual_probe_running=true
local oldlevel,oldparty,oldplayer,oldwild,oldsound=game.level,game.party,game.player,game.zone.wilderness,game.playSound
local passed,failed,recipes,nobles=0,0,0,0
local sound_events,finite,maps,actors={},{},{},{}
local function ck(name,value)
 if value then passed=passed+1 else failed=failed+1 end
 print('[PROBE.MAGECRAFT_VISUALS] '..name..' = '..(value and 'PASS' or 'FAIL'))
end
local function restore()
 game.level,game.party,game.player,game.zone.wilderness,game.playSound=oldlevel,oldparty,oldplayer,oldwild,oldsound
end
local function cleanup()
 for _,a in ipairs(actors) do for h in pairs(a.__particles or {}) do a:removeParticles(h) end end
 for _,m in ipairs(maps) do for _,h in ipairs(m.particles) do h:dieDisplay() end end
 _G.magecraft_visual_probe_running=nil
end
local function summary()
 ck('coverage_21_recipes_and_7_nobles',recipes==21 and nobles==7)
 print(('[PROBE.MAGECRAFT_VISUALS] overall = %s passed=%d failed=%d'):format(failed==0 and 'PASS' or 'FAIL',passed,failed))
 cleanup()
 assert(failed==0,'magecraft native visual probe failed')
end
local function imageAsset(name,path)
 local surface=path and core.display.loadImage('/data/gfx/'..path)
 ck(name,surface and surface:glTexture()~=nil)
end
local function scene()
 local lev=Level.new(1,Map.new(24,24)) lev.zone=game.zone
 lev.map.display_x,lev.map.display_y=0,0
 for x=0,23 do for y=0,23 do lev.map(x,y,Map.TERRAIN,Grid.new{name='visual test floor',type='floor',subtype='floor',display='.',color=colors.WHITE}) lev.map.seens(x,y,true) end end
 game.level,game.zone.wilderness=lev,false
 maps[#maps+1]=lev.map
 local function spawn(x,y,faction)
  local a=Actor.new{name='visual probe actor',image='npc/humanoid_human_fighter.png',type='humanoid',subtype='human',faction=faction or 'players',level=10,max_life=10000,life=10000,combat={dam=1},energy={value=10000},resists={all=0},no_drops=true,no_party_class=true}
  a:move(x,y,true) lev:addEntity(a) actors[#actors+1]=a return a
 end
 local a=spawn(10,10)
 game.player=a game.party=Party.new{name='magecraft visual party'} game.party:addMember(a,{main=true,control='full',keep_between_levels=true})
 S.open(a,{rng=function(lo,hi) return hi end,affinity='earth'})
 local p=P.ensure(a)
 p.elements={fire=true,water=true,earth=true,air=true,ether=true,imaginary=true}
 p.systems={interference=true,reinforcement=true,projection=true,familiar=true,ward=true,transmutation=true}
 p.max_verses=4 p.completed.contracts=true p.materials={catalyst=20,gem=20}
 a:learnTalent(a.T_MAGECRAFT_SIGIL_1,true,1)
 lev.map:setViewerActor(a) lev.map:setViewerFaction('players')
 return a,spawn,lev.map
end
local function nativeEvidence(name,map,who,before,sound_before)
 local found,rendered=0,true
 for _,h in ipairs(map.particles) do
  if not before[h] and h.def and h.def:find('magecraft_',1,true)==1 then
   found=found+1
   rendered=rendered and type(h.ps)=='userdata' and h.gl_texture~=nil and h.ps:isAlive()
   if h.ps then local good=pcall(function() h.ps:toScreen(200,200,true) end) rendered=rendered and good end
   if not h.args.loop then finite[#finite+1]={handle=h,map=map} end
  end
 end
 for _,a in ipairs(actors) do for h in pairs(a.__particles or {}) do
  if not before[h] and h.def and h.def:find('magecraft_',1,true)==1 then
   found=found+1
   rendered=rendered and type(h.ps)=='userdata' and h.gl_texture~=nil and h.ps:isAlive()
   if h.ps then local good=pcall(function() h.ps:toScreen(200,200,true) end) rendered=rendered and good end
  end
 end end
 ck(name..'_native_construct_and_draw',found>0 and rendered)
 local native_sound=false
 for i=sound_before+1,#sound_events do if sound_events[i].sample and sound_events[i].source then native_sound=true end end
 ck(name..'_native_sound_source',native_sound)
 for z=0,map.zdepth-1 do map:displayParticles(z,1) end
end
local function snapshot(map)
 local out={} for _,h in ipairs(map.particles) do out[h]=true end
 for _,a in ipairs(actors) do for h in pairs(a.__particles or {}) do out[h]=true end end
 return out
end
local ok,err=xpcall(function()
 game.playSound=function(self,name,...)
  local source=oldsound(self,name,...)
  local key=type(name)=='table' and name[1] or name
  sound_events[#sound_events+1]={name=key,source=source,sample=self.loaded_sounds[key] and self.loaded_sounds[key].sample}
  return source
 end
 for _,element in ipairs(lib.schema.elements) do for _,system in ipairs(lib.schema.systems) do
  if lib.schema.validCombination(element,system) then
   local a,spawn,map=scene()
   local enemy=spawn(12,10,'enemies')
   local recipe={element=element,system=system,verses=1}
   assert(S.setSigil(a,1,recipe))
   if system=='transmutation' and element=='earth' then a.life=7000 end
   if system=='transmutation' and element=='water' then a.magecraft.heat=8 end
   local target=element=='imaginary' and system=='transmutation' and {x=12,y=12} or enemy
   local before=snapshot(map) local snd=#sound_events local energy=a.energy.value
   local used=a:useTalent(a.T_MAGECRAFT_SIGIL_1,nil,nil,nil,target,true,true)
   local name=element..'_'..system
   ck(name..'_true_useTalent',used and a.energy.value<energy)
   nativeEvidence(name,map,a,before,snd)
   if system=='familiar' then for member in pairs(game.party.members) do if member~=a then imageAsset(name..'_familiar_image',member.image) end end end
   recipes=recipes+1
  end
 end end
 for _,definition in ipairs(U.catalog) do
  local a,spawn,map=scene()
  local good,m=U.contract(a,definition.id) assert(good and m,'contract failed')
  actors[#actors+1]=m
  imageAsset(definition.id..'_servant_image',m.image)
  m:move(11,10,true)
  local target=spawn(12,10,'enemies')
  m.getTarget=function() return target.x,target.y,target end
  S.refill(a) m.energy.value=10000 m.talents_cd={}
  local before=snapshot(map) local snd=#sound_events local energy=m.energy.value
  local used=m:useTalent(m.T_MAGECRAFT_NOBLE,nil,nil,nil,target,true,true)
  ck(definition.id..'_noble_true_useTalent',used and m.energy.value<energy and target.life<10000 and U.state(a).noble_charges==0)
  nativeEvidence(definition.id..'_noble',map,m,before,snd)
  nobles=nobles+1
 end
 local a,spawn,map=scene()
 assert(S.setSigil(a,1,{element='water',system='reinforcement',verses=2}))
 local began=a:useTalent(a.T_MAGECRAFT_SIGIL_1,nil,nil,nil,a,true,true)
 local chanting=a:hasEffect(a.EFF_MAGECRAFT_CHANTING)
 local chant_handle=chanting and chanting.visual
 ck('true_multi_turn_cast_owns_live_chant',began and a.magecraft.pending and chant_handle and type(chant_handle.ps)=='userdata' and chant_handle.ps:isAlive() and a.__particles[chant_handle])
 if chant_handle and chant_handle.ps then chant_handle.ps:toScreen(200,200,true) end
 a:actBase() a:actBase()
 local ward=a:hasEffect(a.EFF_MAGECRAFT_WARD)
 ck('chant_completion_replaces_owned_visual',not a.magecraft.pending and not a:hasEffect(a.EFF_MAGECRAFT_CHANTING) and chant_handle.ps==nil and ward and ward.visual and ward.visual.ps and ward.visual.ps:isAlive())
 a,spawn,map=scene()
 assert(S.setSigil(a,1,{element='water',system='reinforcement',verses=2}))
 assert(a:useTalent(a.T_MAGECRAFT_SIGIL_1,nil,nil,nil,a,true,true))
 local interrupted=a:hasEffect(a.EFF_MAGECRAFT_CHANTING).visual
 local od=a:getOd()
 a:move(10,11,true)
 ck('real_movement_interrupt_reclaims_chant',not a.magecraft.pending and interrupted.ps==nil and not a.__particles[interrupted] and a:getOd()==od)
 a,spawn,map=scene()
 local direct=V.emit(a,'hit','fire',11,10)
 local attached=V.attach(a,'ward','water')
 ck('map_actor_registration_positive_control',map.z_particles[direct.zdepth][direct] and not a.__particles[direct] and a.__particles[attached] and not map.z_particles[direct.zdepth][attached])
 ck('map_actor_native_render_positive_control',type(direct.ps)=='userdata' and direct.ps:isAlive() and type(attached.ps)=='userdata' and attached.ps:isAlive())
 direct.ps:toScreen(200,200,true) attached.ps:toScreen(200,200,true)
 finite[#finite+1]={handle=direct,map=map}
 V.detach(a,attached)
 ck('actor_remove_stops_native_handle',not a.__particles[attached] and attached.ps==nil)
 ck('finite_emitters_observed',#finite>=28)
end,debug.traceback)
restore()
if not ok then ck('exception',false) print('[PROBE.MAGECRAFT_VISUALS] '..tostring(err):gsub('[\128-\255]','?')) summary() return end
local attempts=0
local function poll()
 local ok,err=xpcall(function()
  attempts=attempts+1
  local alive=0
  for _,entry in ipairs(finite) do local h=entry.handle if h.ps and h.ps:isAlive() then alive=alive+1 h.ps:toScreen(200,200,true) end end
  if alive>0 and attempts<100 then game:registerTimer(.1,poll) return end
  ck('finite_native_emitters_expire',alive==0)
  local removed=true
  for _,map in ipairs(maps) do for z=0,map.zdepth-1 do map:displayParticles(z,1) end map:removeParticleEmitters() end
  for _,entry in ipairs(finite) do for _,h in ipairs(entry.map.particles) do if h==entry.handle then removed=false end end end
  ck('finite_emitters_removed_by_engine_display',removed)
  summary()
 end,debug.traceback)
 if not ok then restore() cleanup() print('[PROBE.MAGECRAFT_VISUALS] async_exception = FAIL '..tostring(err):gsub('[\128-\255]','?')) end
end
game:registerTimer(.1,poll)
print('[PROBE.MAGECRAFT_VISUALS] awaiting actual native finite-emitter expiry; read final overall tag')
