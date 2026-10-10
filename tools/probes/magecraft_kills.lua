-- Scratch true Actor death attribution, persistent victim credit and ZIP reload UID changes.
local lib=assert(_G.__magecraft,'missing magecraft library')
local P=assert(lib.progression,'missing progression')
assert(P.recordDeath,'missing persistent death-credit API; restart scratch with latest addon')
local Actor,Map,Level,Grid=require 'mod.class.Actor',require 'engine.Map',require 'engine.Level',require 'mod.class.Grid'
local Savefile=require 'engine.Savefile'
local oldlevel,oldwild,previous=game.level,game.zone.wilderness,Savefile:getCurrent()
local player=game.party:findMember{main=true}
local oldkills,oldkinds,oldlast=player.all_kills,player.all_kills_kind,player.last_kill_turn
player.all_kills=table.clone(player.all_kills or {},true)
player.all_kills_kind=table.clone(player.all_kills_kind or {},true)
local passed,failed=0,0
local function ck(name,value)
 if value then passed=passed+1 else failed=failed+1 end
 print('[PROBE.MAGECRAFT_KILLS] '..name..' = '..(value and 'PASS' or 'FAIL'))
end
local ok,err=xpcall(function()
 local lev=Level.new(1,Map.new(18,18)) lev.zone=game.zone
 for x=0,17 do for y=0,17 do lev.map(x,y,Map.TERRAIN,Grid.new{name='kill probe floor',type='floor',subtype='floor',display='.',color=colors.WHITE}) end end
 game.level,game.zone.wilderness=lev,false
 local function spawn(x,y,faction)
  local a=Actor.new{name='magecraft kill probe',type='humanoid',subtype='human',faction=faction or 'enemies',rank=1,level=1,max_life=100,life=100,combat={dam=1},energy={value=10000},no_drops=true,exp_worth=0}
  a:move(x,y,true) lev:addEntity(a) return a
 end
 local owner=spawn(3,3,'players') owner.name='magecraft-kills-owner' owner.player=true
 local p=P.ensure(owner)
 local victim=spawn(5,3)
 victim:die(owner)
 ck('hostile_true_death_credits_player',victim.dead and p.kills==1 and victim.magecraft_death_credited==true)
 ck('preopening_kill_does_not_open_circuits',not owner.magecraft.opened and not owner:knowTalent(owner.T_MAGECRAFT_OD_POOL))
 local sequence=p.encounter_sequence
 ck('death_uses_persisted_sequence',type(sequence)=='number' and sequence>=1 and p.encounters['death:'..sequence] and not p.encounters['actor:'..victim.uid])
 victim:die(owner)
 ck('repeated_dead_callback_no_credit',p.kills==1 and p.encounter_sequence==sequence)
 victim.dead=false victim.life=100 victim:move(5,3,true) lev:addEntity(victim)
 victim:die(owner)
 ck('revived_credited_victim_no_credit',p.kills==1 and p.encounter_sequence==sequence)
 local servant=spawn(3,5,'players') servant.summoner=owner servant.summoner_gain_exp=true
 local indirect=spawn(5,5) indirect:die(servant)
 ck('servant_true_kill_credits_owner',indirect.dead and p.kills==2 and indirect.magecraft_death_credited==true and not servant.magecraft)
 local summon=spawn(5,7) summon.summoner=spawn(7,7)
 summon:die(owner)
 ck('enemy_summon_death_excluded',summon.dead and p.kills==2 and not summon.magecraft_death_credited)
 local friend=spawn(5,9,'players') friend:die(owner)
 ck('friendly_death_excluded',friend.dead and p.kills==2 and not friend.magecraft_death_credited)
 local resurrect=spawn(5,11) resurrect.self_resurrect=1
 resurrect:die(owner)
 ck('engine_resurrection_does_not_credit',not resurrect.dead and p.kills==2 and not resurrect.magecraft_death_credited)
 resurrect:die(owner)
 ck('final_death_after_resurrection_credits_once',resurrect.dead and p.kills==3 and resurrect.magecraft_death_credited==true and p.materials.essence==1)
 owner.magecraft_probe_victim=victim
 local uid,sequence_before=victim.uid,p.encounter_sequence
 savefile_pipe:push('magecraft-kills-roundtrip','entity',owner,'engine.Savefile') savefile_pipe:forceWait()
-- SavefilePipe.lua:250-265 finishes synchronously; Game.lua:293-308 otherwise resumes the dead registered thread once more.
local completed_save_co=savefile_pipe.co
if completed_save_co and game:getCoroutine('savefilepipe')==completed_save_co and coroutine.status(completed_save_co)=='dead' and #savefile_pipe.pipe==0 and (not savefile_pipe.waiton or not next(savefile_pipe.waiton)) then game:registerCoroutine('savefilepipe',nil) end

 local save=Savefile.new('magecraft-kills-roundtrip')
 local loaded=assert(save:loadEntity('magecraft-kills-owner'),'missing reloaded owner')
 local q=P.ensure(loaded)
 local corpse=assert(loaded.magecraft_probe_victim,'missing reloaded corpse')
 ck('disk_roundtrip_changes_uid_preserves_credit',corpse.uid~=uid and corpse.magecraft_death_credited==true and q.encounter_sequence==sequence_before and q.kills==3)
 corpse.dead=false corpse.life=100 corpse:move(6,12,true) lev:addEntity(corpse)
 corpse:die(loaded)
 ck('reloaded_revived_victim_no_credit',q.kills==3 and q.encounter_sequence==sequence_before)
 local nextvictim=spawn(8,12)
 q.encounters['actor:'..nextvictim.uid]=true
 nextvictim:die(loaded)
 ck('new_victim_ignores_legacy_uid_collision',q.kills==4 and q.encounter_sequence>sequence_before and nextvictim.magecraft_death_credited==true)
 ck('death_marker_is_plain_serializable_value',type(nextvictim.magecraft_death_credited)=='boolean' and type(q.encounter_sequence)=='number')
end,debug.traceback)
game.level,game.zone.wilderness=oldlevel,oldwild
player.all_kills,player.all_kills_kind,player.last_kill_turn=oldkills,oldkinds,oldlast
Savefile:setCurrent(previous)
if not ok then failed=failed+1 print('[PROBE.MAGECRAFT_KILLS] exception = FAIL '..tostring(err):gsub('[\128-\255]','?')) end
print(('[PROBE.MAGECRAFT_KILLS] overall = %s passed=%d failed=%d'):format(failed==0 and passed>=14 and 'PASS' or 'FAIL',passed,failed))
assert(failed==0 and passed>=14,'magecraft true-kill probe incomplete or failed')
