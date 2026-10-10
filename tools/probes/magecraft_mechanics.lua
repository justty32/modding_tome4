-- Scratch memory-map integration: distinct spell behavior and real Actor callbacks.
local lib = assert(_G.__magecraft, 'missing magecraft library')
local Map, Level = require 'engine.Map', require 'engine.Level'
local Grid, Actor = require 'mod.class.Grid', require 'mod.class.Actor'
local DamageType = require 'engine.DamageType'
local S, C = lib.state, lib.caster
local P = lib.progression or dofile('/data-magecraft/lib/progression.lua')
local oldlevel, oldwild = game.level, game.zone.wilderness
local passed, failed = 0, 0
local function ck(name, value)
 if value then passed=passed+1 else failed=failed+1 end
 print('[PROBE.MAGECRAFT_MECHANICS] '..name..' = '..(value and 'PASS' or 'FAIL'))
end
local ok, err = xpcall(function()
 game.zone.wilderness=false
 local function scene(element, system)
  local lev=Level.new(1,Map.new(18,18))
  lev.zone=game.zone
  for x=0,17 do for y=0,17 do lev.map(x,y,Map.TERRAIN,Grid.new{name='mechanics ground',type='floor',subtype='floor',display='.',color=colors.WHITE}) end end
  game.level=lev
  local function spawn(x,y,faction)
   local a=Actor.new{name='mechanics actor',type='humanoid',subtype='human',faction=faction or 'enemies',level=1,max_life=5000,life=5000,combat_armor=0,combat_def=0,combat={dam=1},energy={value=10000},resists={all=0},no_drops=true}
   a:move(x,y,true) lev:addEntity(a) return a
  end
  local a=spawn(4,8,'players')
  local s=S.open(a,{rng=function(lo,hi) return hi end,affinity='fire'})
  P.ensure(a)
  if s.progression then s.progression.elements={fire=true,water=true,earth=true,air=true,ether=true,imaginary=true} s.progression.systems={interference=true,reinforcement=true,projection=true,transmutation=true,familiar=true,ward=true} s.progression.max_verses=4 end
  assert(S.setSigil(a,1,{element=element,system=system,verses=1}))
  return a,spawn,lev
 end
 local function cast(a,t) return C.begin(a,1,nil,t and {tx=t.x,ty=t.y}) end
 local a,spawn=scene('air','interference')
 local target=spawn(7,8)
 ck('air_disarms_and_damages',cast(a,target) and target.life<5000 and target:hasEffect(target.EFF_DISARMED))
 ck('real_enemy_hit_records_research',a.magecraft.progression and a.magecraft.progression.casts['air:interference:1'])
 a,spawn=scene('air','projection') target=spawn(7,10)
 ck('air_pull_uses_target_center',cast(a,{x=7,y=8}) and target.x==7 and target.y==9 and target.life<5000)
 a,spawn=scene('fire','reinforcement')
 local fired,result=cast(a)
 ck('safe_buff_no_research',fired and result.effective==false and not a.magecraft.progression.casts['fire:reinforcement:1'])
 a:removeEffect(a.EFF_MAGECRAFT_REINFORCED)
 target=spawn(6,8)
 fired,result=cast(a)
 ck('threatened_new_buff_earns_research',fired and result.effective==true and a.magecraft.progression.casts['fire:reinforcement:1'])
 local control=a.magecraft.control
 fired,result=cast(a)
 ck('threatened_refresh_no_research',fired and result.effective==false and a.magecraft.control==control)
 a,spawn=scene('earth','transmutation') target=spawn(6,8)
 a.life=4000
 fired,result=cast(a)
 ck('threatened_actual_heal_earns_research',fired and result.effective==true and a.life>4000 and a.magecraft.progression.casts['earth:transmutation:1'])
 a.life=a.max_life
 local payment=a:getOd()
 ck('threatened_full_heal_rejected_without_cost',not cast(a) and a:getOd()==payment)
 a,spawn=scene('earth','projection') target=spawn(7,8)
 local other=spawn(7,9)
 ck('earth_pins_multiple_targets',cast(a,target) and target.life<5000 and other.life<5000 and target:hasEffect(target.EFF_PINNED) and other:hasEffect(other.EFF_PINNED))
 a,spawn=scene('ether','interference') target=spawn(7,8)
 ck('ether_silences',cast(a,target) and target.life<5000 and target:hasEffect(target.EFF_SILENCED))
 a,spawn=scene('imaginary','interference') target=spawn(7,8)
 ck('imaginary_reduces_outgoing_damage',cast(a,target) and target.life<5000 and target:hasEffect(target.EFF_MAGECRAFT_WEAKENED) and target.inc_damage.all<0)
 a=scene('air','reinforcement')
 local speed,armor=a.global_speed_add or 0,a.combat_armor or 0
 ck('haste_has_armor_tradeoff',cast(a) and (a.global_speed_add or 0)>speed and a.combat_armor<armor)
 a:removeEffect(a.EFF_MAGECRAFT_HASTE)
 ck('haste_removal_restores_stats',(a.global_speed_add or 0)==speed and a.combat_armor==armor)
 a=scene('fire','projection')
 ck('flame_weapon_adds_melee_fire',cast(a) and a:hasEffect(a.EFF_MAGECRAFT_BLADE) and a.melee_project[DamageType.FIRE]>0)
 a:removeEffect(a.EFF_MAGECRAFT_BLADE)
 ck('flame_weapon_removal_cleans_modifier',not a.melee_project or not a.melee_project[DamageType.FIRE] or a.melee_project[DamageType.FIRE]==0)
 a=scene('earth','transmutation')
 local od=a:getOd()
 ck('full_life_repair_costs_nothing',not cast(a) and a:getOd()==od)
 a.life=4000
 ck('repair_heals_and_pays',cast(a) and a.life>4000 and a.life<=5000 and a:getOd()<od)
 ck('support_does_not_farm_research',not a.magecraft.progression.casts['earth:transmutation:1'])
 a=scene('water','transmutation') od=a:getOd()
 ck('cold_conversion_cannot_farm_od',not cast(a) and a:getOd()==od and a.magecraft.heat==0)
 a.magecraft.heat=8
 ck('conversion_removes_heat_at_net_cost',cast(a) and a.magecraft.heat<8 and a:getOd()<od)
 a,spawn=scene('imaginary','transmutation') target=spawn(7,8) od=a:getOd()
 ck('blink_occupied_no_payment',not cast(a,target) and a:getOd()==od and a.x==4 and a.y==8)
 ck('blink_moves_to_empty_tile',cast(a,{x=7,y=7}) and a.x==7 and a.y==7 and a:getOd()<od)
 a=scene('ether','ward')
 ck('spellguard_resistance_and_slow',cast(a) and a:hasEffect(a.EFF_MAGECRAFT_SPELLGUARD) and (a.resists[DamageType.FIRE] or 0)>0 and (a.movement_speed or 1)<1)
 a:move(9,8,true)
 ck('leave_field_loses_buff_immediately',not a:hasEffect(a.EFF_MAGECRAFT_SPELLGUARD))
 a:move(4,8,true) a:actBase()
 ck('reenter_live_field_recovers_buff',a:hasEffect(a.EFF_MAGECRAFT_SPELLGUARD))
 for i=1,8 do a:actBase() end
 ck('field_expires_without_permanent_buff',not a.magecraft.field and not a:hasEffect(a.EFF_MAGECRAFT_SPELLGUARD))
 a=scene('imaginary','ward')
 ck('phase_defense_has_damage_tradeoff',cast(a) and a:hasEffect(a.EFF_MAGECRAFT_PHASE) and a.combat_def>0 and a.inc_damage.all<0)
 a:move(9,8,true)
 ck('phase_leave_clears_tradeoff',not a:hasEffect(a.EFF_MAGECRAFT_PHASE) and a.combat_def==0 and (a.inc_damage.all or 0)==0)
end,debug.traceback)
game.level,game.zone.wilderness=oldlevel,oldwild
if not ok then failed=failed+1 print('[PROBE.MAGECRAFT_MECHANICS] exception = FAIL '..tostring(err):gsub('[\128-\255]','?')) end
print(('[PROBE.MAGECRAFT_MECHANICS] overall = %s passed=%d failed=%d'):format(failed==0 and passed>=28 and 'PASS' or 'FAIL',passed,failed))
assert(failed==0 and passed>=28,'magecraft mechanics incomplete or failed')
