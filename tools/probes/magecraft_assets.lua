-- Actual entity image upload, warning talent/on_act/death and real changeLevel ground cleanup; scratch only.
local lib=assert(_G.__magecraft,'missing magecraft')
local Map,Actor=require 'engine.Map',require 'mod.class.Actor'
local Savefile=require 'engine.Savefile'
local previous=Savefile:getCurrent()
local p=game.player
local old={zone=game.zone.short_name,level=game.level.level,x=p.x,y=p.y,turn=game.turn}
local passed,failed=0,0
local function ck(name,value) if value then passed=passed+1 else failed=failed+1 end print('[PROBE.MAGECRAFT_ASSETS] '..name..' = '..(value and 'PASS' or 'FAIL')) end
local function imageAsset(name,path)
 local surface=path and game.level.map.tiles:loadImage(path)
 ck(name,surface and surface:glTexture()~=nil)
end
local ok,err=xpcall(function()
 game:changeLevel(1,'magecraft+academy',{direct_switch=true})
 local npcids={'MENTOR','SUPPLIER','CONTRACTOR','RESEARCHER','SKIRMISHER','NULLIFIER','ELEMENTAL','DRAINER','GUARDIAN_1','GUARDIAN_2','GUARDIAN_3'}
 local images={}
 for _,id in ipairs(npcids) do
  local a=assert(game.zone:makeEntityByName(game.level,'actor','MAGECRAFT_'..id),'missing npc '..id)
  imageAsset('npc_'..id,a.image)
  images[a.image]=true
 end
 local n=0 for _ in pairs(images) do n=n+1 end ck('eleven_npc_images_distinct',n==11)
 for _,id in ipairs{'REAGENT','CORE','CATALYST','RESEARCH_GEM','OD_GEM','AMPLIFIER','ECONOMIZER','STABILIZER'} do
  local o=assert(game.zone:makeEntityByName(game.level,'object','MAGECRAFT_'..id),'missing object '..id)
  imageAsset('object_'..id,o.image)
 end
 for _,id in ipairs{'DISRUPT','SILENCE','DRAIN','ERUPTION'} do local t=p:getTalentFromId(p['T_MAGECRAFT_'..id]) imageAsset('enemy_talent_'..id,t.image) end
 local function enemy(x,y)
  local a=assert(game.zone:makeEntityByName(game.level,'actor','MAGECRAFT_ELEMENTAL'))
  a.no_drops=true a.energy.value=10000 a.never_act=true a.ai_target={} a:move(x,y,true) game.level:addEntity(a)
  return a
 end
 local a=enemy(10,9)
 local target=Actor.new{name='visual warning target',type='humanoid',subtype='human',faction='players',level=1,max_life=10000,life=10000,combat={dam=1},energy={value=10000},no_drops=true}
 target:move(12,9,true) game.level:addEntity(target)
 a.getTarget=function() return target.x,target.y,target end
 local life=target.life
 local used=a:useTalent(a.T_MAGECRAFT_ERUPTION,nil,nil,nil,target,true,true)
 local h=a.magecraft_blast_marker
 ck('warning_true_talent_before_damage',used and h and h.ps and h.ps:isAlive() and a.magecraft_blast and target.life==life)
 ck('warning_fixed_map_registration',h and h.x==target.x and h.y==target.y and game.level.map.z_particles[h.zdepth][h] and not a.__particles[h])
 if h and h.ps then h.ps:toScreen(200,200,true) end
 game.turn=game.turn+1 a.energy.value=10000 a:act()
 ck('warning_real_act_detonates_cleans_handle',target.life<life and not a.magecraft_blast and not a.magecraft_blast_marker and h.ps==nil)
 a.energy.value=10000 a.talents_cd={}
 assert(a:useTalent(a.T_MAGECRAFT_ERUPTION,nil,nil,nil,target,true,true))
 local deadmarker=a.magecraft_blast_marker
 a:die(target)
 ck('warning_actor_death_stops_native_handle',a.dead and not a.magecraft_blast_marker and not a.magecraft_blast and deadmarker.ps==nil)
 local b=enemy(10,9) b.getTarget=function() return target.x,target.y,target end
 assert(b:useTalent(b.T_MAGECRAFT_ERUPTION,nil,nil,nil,target,true,true))
 b.getTarget=nil
 local marker=b.magecraft_blast_marker
 local s=lib.state.open(target,{rng=function(lo,hi) return hi end,affinity='ether'})
 local q=lib.progression.ensure(target) q.elements.ether=true q.systems.ward=true
 assert(lib.state.setSigil(target,1,{element='ether',system='ward',verses=1}))
 target:learnTalent(target.T_MAGECRAFT_SIGIL_1,true,1)
 target.energy.value=10000
 assert(target:useTalent(target.T_MAGECRAFT_SIGIL_1,nil,nil,nil,target,true,true))
 local field=target.magecraft_field_visual
 ck('field_before_transition_native_and_buff',field and field.ps and field.ps:isAlive() and target:hasEffect(target.EFF_MAGECRAFT_SPELLGUARD))
 game:changeLevel(1,'magecraft+leyline',{direct_switch=true})
 ck('true_changelevel_clears_warning',not b.magecraft_blast_marker and not b.magecraft_blast and marker.ps==nil)
 ck('true_changelevel_clears_field_and_buff',not target.magecraft.field and not target.magecraft_field_visual and field.ps==nil and not target:hasEffect(target.EFF_MAGECRAFT_SPELLGUARD) and not target:hasEffect(target.EFF_MAGECRAFT_PHASE))
 savefile_pipe:push('magecraft-ground-cleanup','entity',target,'engine.Savefile') savefile_pipe:forceWait()
-- SavefilePipe.lua:250-265 finishes synchronously; Game.lua:293-308 otherwise resumes the dead registered thread once more.
local completed_save_co=savefile_pipe.co
if completed_save_co and game:getCoroutine('savefilepipe')==completed_save_co and coroutine.status(completed_save_co)=='dead' and #savefile_pipe.pipe==0 and (not savefile_pipe.waiton or not next(savefile_pipe.waiton)) then game:registerCoroutine('savefilepipe',nil) end

 local save=Savefile.new('magecraft-ground-cleanup')
 local loaded=assert(save:loadEntity('visual warning target'),'missing ground cleanup actor')
 ck('ground_cleanup_disk_roundtrip_distinct',loaded~=target and loaded.magecraft~=target.magecraft)
 ck('ground_cleanup_survives_disk_roundtrip',not loaded.magecraft.field and not loaded.magecraft_field_visual and not loaded:hasEffect(loaded.EFF_MAGECRAFT_SPELLGUARD) and not loaded:hasEffect(loaded.EFF_MAGECRAFT_PHASE))
end,debug.traceback)
if not ok then ck('exception',false) print('[PROBE.MAGECRAFT_ASSETS] '..tostring(err):gsub('[\128-\255]','?')) end
local restored,why=pcall(function() game:changeLevel(old.level,old.zone,{direct_switch=true}) p:move(old.x,old.y,true) end)
game.turn=old.turn
Savefile:setCurrent(previous)
ck('restored_origin',restored and game.zone.short_name==old.zone)
if not restored then print('[PROBE.MAGECRAFT_ASSETS] '..tostring(why):gsub('[\128-\255]','?')) end
print(('[PROBE.MAGECRAFT_ASSETS] overall = %s passed=%d failed=%d'):format(failed==0 and passed>=34 and 'PASS' or 'FAIL',passed,failed))
assert(failed==0 and passed>=34,'magecraft asset and warning probe failed')
