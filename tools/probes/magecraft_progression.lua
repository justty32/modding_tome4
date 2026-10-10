-- Scratch actual Actor research ledger, spending, minimum circuits and disk roundtrip.
local lib=assert(_G.__magecraft,'missing magecraft library')
local P=lib.progression or dofile('/data-magecraft/lib/progression.lua')
local S,F=lib.state,lib.formula
local Actor,Savefile=require 'mod.class.Actor',require 'engine.Savefile'
local previous=Savefile:getCurrent()
local oldzone=game.zone.short_name
local passed,failed=0,0
local function ck(name,value)
 if value then passed=passed+1 else failed=failed+1 end
 print('[PROBE.MAGECRAFT_PROGRESSION] '..name..' = '..(value and 'PASS' or 'FAIL'))
end
local function count(t) local n=0 for _ in pairs(t) do n=n+1 end return n end
local ok,err=xpcall(function()
 local a=Actor.new{name='magecraft-progression-roundtrip',type='humanoid',subtype='human',faction='players',level=1,max_life=5000,life=5000,combat={dam=1},energy={value=10000},resists={all=0},money=0}
 a.x,a.y=game.player.x,game.player.y
 game.zone.short_name='magecraft+academy'
 local p,s=P.ensure(a)
 S.reveal(a,{rng=function(lo) return lo end,affinity='earth',origin='preservation'})
 ck('fresh_progression_is_locked',not s.opened and p.max_verses==1 and not p.systems.projection and not p.elements.air)
 a.money=60
 ck('opening_requires_adventure',not P.open(a,'gold','preservation') and a.money==60 and not s.opened)
 P.enter(a,{short_name='progression-probe'},1)
 local essence=p.materials.essence
 P.enter(a,{short_name='progression-probe'},1)
 ck('repeated_level_no_material_farm',essence==1 and p.materials.essence==essence)
 a.money=59
 ck('opening_insufficient_no_charge',not P.open(a,'gold','preservation') and a.money==59 and not s.opened)
 a.money=60
 game.zone.short_name='progression-probe'
 ck('opening_outside_academy_atomic',not P.open(a,'gold','preservation') and a.money==60 and not s.opened)
 game.zone.short_name='magecraft+academy'
 ck('opening_invalid_origin_atomic',not P.open(a,'gold','unknown') and a.money==60 and not s.opened)
 ck('paid_open_keeps_minimum_circuits',P.open(a,'gold','preservation') and a.money==0 and s.circuits.quantity==10 and s.circuits.quality==1 and a:getMaxOd()==30 and p.max_verses==1)
 a:incOd(-5)
 local od=a:getOd()
 ck('repeat_open_no_refill_or_reroll',not P.open(a,'gold','preservation') and a:getOd()==od and s.circuits.quantity==10 and a.money==0)
 ck('locked_recipe_cannot_be_written',not S.setSigil(a,1,{element='air',system='interference',verses=1}))
 local before=p.materials.essence
 ck('insufficient_research_atomic',not P.claim(a,'air') and a.money==0 and p.materials.essence==before and not p.elements.air)
 local recipe={element='fire',system='interference',verses=1}
 ck('ineffective_cast_no_progress',not P.recordCast(a,recipe,{effective=false}) and count(p.casts)==0)
 for i=1,10 do P.recordCast(a,recipe,{effective=true}) end
 ck('repeated_cast_does_not_farm_diversity',count(p.casts)==1)
 for i=1,10 do P.recordEncounter(a,'same-enemy') end
 ck('repeated_enemy_does_not_farm_kills',p.kills==1)
 a.money=10000
 P.addMaterial(a,'essence',200) P.addMaterial(a,'core',3)
 local recipes={{element='water',system='interference',verses=1},{element='earth',system='interference',verses=1}}
 for _,r in ipairs(recipes) do P.recordCast(a,r,{effective=true}) end
 for i=1,30 do P.recordEncounter(a,'enemy-'..i) end
 local gold,material=a.money,p.materials.essence
 game.zone.short_name='progression-probe'
 ck('research_outside_academy_atomic',not P.claim(a,'air') and a.money==gold and p.materials.essence==material and not p.elements.air)
 game.zone.short_name='magecraft+academy'
 ck('higher_verse_requires_prerequisite',not P.claim(a,'verses4') and a.money==gold and p.materials.essence==material and p.max_verses==1)
 ck('air_research_spends_exact_cost',P.claim(a,'air') and p.elements.air and a.money==gold-50 and p.materials.essence==material-3)
 gold,material=a.money,p.materials.essence
 ck('duplicate_research_is_atomic',not P.claim(a,'air') and a.money==gold and p.materials.essence==material)
 ck('researched_recipe_can_be_written',S.setSigil(a,1,{element='air',system='interference',verses=1}))
 ck('second_verse_expands_lowest_capacity',P.claim(a,'verses2') and p.max_verses==2 and a:getMaxOd()>=65 and s.circuits.quantity==10 and s.circuits.quality==1)
 ck('capacity_research_does_not_refill',a:getOd()==od)
 for _,element in ipairs{'fire','water','earth','air'} do for verses=1,2 do P.recordCast(a,{element=element,system='interference',verses=verses},{effective=true}) end end
 ck('third_verse_reachable',P.claim(a,'verses3') and p.max_verses==3 and a:getMaxOd()>=120)
 for _,element in ipairs{'fire','water','earth'} do P.recordCast(a,{element=element,system='interference',verses=3},{effective=true}) end
 ck('fourth_verse_reachable',P.claim(a,'verses4') and p.max_verses==4 and a:getMaxOd()>=190)
 local high={element='fire',system='interference',verses=4}
 local result=F.evaluate(s,high,{heat=0})
 ck('lowest_circuits_can_pay_highest_spell',result.valid and result.od_cost<=a:getMaxOd() and P.available(a,high))
 ck('slot_extension_learns_actual_talent',P.claim(a,'slot4') and s.slot_capacity==4 and a:knowTalent(a.T_MAGECRAFT_SIGIL_4))
 s.summoning=s.summoning or {} s.summoning.reserved_od=30
 S.refresh(a)
 local maximum=a:getMaxOd()
 ck('reserved_supply_coexists_with_progression',maximum==160 and P.claim(a,'projection') and a:getMaxOd()==maximum and s.summoning.reserved_od==30)
 assert(S.setSigil(a,4,high))
 savefile_pipe:push('magecraft-progression-roundtrip','entity',a,'engine.Savefile') savefile_pipe:forceWait()
-- SavefilePipe.lua:250-265 finishes synchronously; Game.lua:293-308 otherwise resumes the dead registered thread once more.
local completed_save_co=savefile_pipe.co
if completed_save_co and game:getCoroutine('savefilepipe')==completed_save_co and coroutine.status(completed_save_co)=='dead' and #savefile_pipe.pipe==0 and (not savefile_pipe.waiton or not next(savefile_pipe.waiton)) then game:registerCoroutine('savefilepipe',nil) end

 local save=Savefile.new('magecraft-progression-roundtrip')
 local b=save:loadEntity('magecraft-progression-roundtrip')
 ck('disk_roundtrip_distinct_actor',b and b~=a and b.magecraft~=s)
 assert(b,'missing loaded actor')
 local q,t=P.ensure(b)
 ck('disk_research_and_innate_preserved',q.completed.air and q.completed.verses4 and q.completed.slot4 and q.max_verses==4 and t.circuits.quantity==10 and t.circuits.quality==1)
 ck('disk_ledger_and_costs_preserved',b.money==a.money and q.materials.essence==p.materials.essence and q.kills==p.kills and count(q.casts)==count(p.casts))
 ck('disk_capacity_reservation_and_sigil',b:getMaxOd()==maximum and t.summoning.reserved_od==30 and t.slot_capacity==4 and t.sigils[4].verses==4)
 gold,material=b.money,q.materials.essence
 ck('loaded_research_cannot_be_claimed_again',not P.claim(b,'air') and b.money==gold and q.materials.essence==material)
end,debug.traceback)
game.zone.short_name=oldzone
Savefile:setCurrent(previous)
if not ok then failed=failed+1 print('[PROBE.MAGECRAFT_PROGRESSION] exception = FAIL '..tostring(err):gsub('[\128-\255]','?')) end
print(('[PROBE.MAGECRAFT_PROGRESSION] overall = %s passed=%d failed=%d'):format(failed==0 and passed>=30 and 'PASS' or 'FAIL',passed,failed))
assert(failed==0 and passed>=30,'magecraft progression incomplete or failed')
