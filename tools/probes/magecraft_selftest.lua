-- 在獨立記憶體地圖以真 Actor API 驗證 Magecraft；只供 scratch playtest，結束還原目前關卡。
-- tools/playtest.sh probe magecraft_selftest；可重跑，整體結果必須 PASS。
-- 移動／受擊走 mod.class.Actor；傷害走 Actor:project，詠唱推進用 caster.tick。
local lib = _G.__magecraft
if not lib then print('[PROBE.MAGECRAFT_SELFTEST] overall = FAIL missing_library') return end
local Map = require 'engine.Map'
local Level = require 'engine.Level'
local Grid = require 'mod.class.Grid'
local Actor = require 'mod.class.Actor'
local oldlevel, oldwild = game.level, game.zone.wilderness
game.zone.wilderness = false
local all, count = true, 0
local function ck(name, ok) count = count + 1 all = all and not not ok print(('[PROBE.MAGECRAFT_SELFTEST] %s = %s'):format(name, ok and 'PASS' or 'FAIL')) end
local ok, err = xpcall(function()
local lev = Level.new(1, Map.new(12, 12))
lev.zone = game.zone
for x = 0, 11 do for y = 0, 11 do lev.map(x, y, Map.TERRAIN, Grid.new{name='probe ground',type='floor',subtype='floor',display='.',color=colors.WHITE}) end end
local a = Actor.new{name='magecraft tester',type='humanoid',subtype='human',faction='players',level=1,max_life=5000,life=5000,combat_armor=0,combat_def=0,combat={dam=1},energy={value=10000},resists={all=0},no_drops=true}
local d = Actor.new{name='magecraft dummy',type='humanoid',subtype='human',faction='enemies',level=1,max_life=5000,life=5000,combat_armor=0,combat_def=0,combat={dam=1},energy={value=10000},resists={all=0},no_drops=true}
game.level = lev
a:move(3,3,true) lev:addEntity(a)
d:move(5,3,true) lev:addEntity(d)
local S, C = lib.state, lib.caster
local s = S.open(a, {rng=function(lo,hi) return hi end,affinity='fire'})
local P=lib.progression or dofile('/data-magecraft/lib/progression.lua')
local p=P.ensure(a)
p.elements={fire=true,water=true,earth=true,air=true,ether=true,imaginary=true}
p.systems={interference=true,reinforcement=true,projection=true,familiar=true,ward=true,transmutation=true}
p.max_verses=4
local q, quality, affinity = s.circuits.quantity, s.circuits.quality, s.affinity
a:incOd(7-a:getOd())
S.open(a, {rng=function(lo) return lo end,affinity='water'})
ck('open_idempotent', a:getOd()==7 and s.circuits.quantity==q and s.circuits.quality==quality and s.affinity==affinity)
local function reset(element, system, verses)
C.interrupt(a, 'probe reset')
a:removeEffect(a.EFF_MAGECRAFT_WARD)
a:removeEffect(a.EFF_MAGECRAFT_REINFORCED)
s = S.ensure(a) s.progression.casts={} s.heat = 0 s.control = 0 a.life = a.max_life S.refill(a)
S.setSigil(a, 1, {element=element,system=system,verses=verses})
end
local function complete() for i=1,10 do if not S.ensure(a).pending then return end C.tick(a) end end
reset('fire','interference',1)
a:learnTalent(a.T_MAGECRAFT_SIGIL_1,true,1)
local energy, payment = a.energy.value, a:getOd()
local used = a:useTalent(a.T_MAGECRAFT_SIGIL_1,nil,nil,nil,d,true,true)
ck('use_talent_success_energy',used and a.energy.value<energy and a:getOd()<payment)
reset('fire','interference',1)
energy, payment = a.energy.value, a:getOd()
used = a:useTalent(a.T_MAGECRAFT_SIGIL_1,nil,nil,nil,{x=4,y=4},true,true)
ck('use_talent_invalid_no_energy',not used and a.energy.value==energy and a:getOd()==payment)
used = a:useTalent(a.T_MAGECRAFT_SIGIL_1,nil,nil,nil,{},true,true)
ck('use_talent_cancel_no_energy',not used and a.energy.value==energy and a:getOd()==payment)
reset('fire','interference',1)
local life, od = d.life, a:getOd()
local cast = C.begin(a,1,nil,{tx=d.x,ty=d.y})
ck('bolt_damage_and_burn',cast and d.life<life and d:hasEffect(d.EFF_MAGECRAFT_SCORCHED))
ck('bolt_payment_heat_control',a:getOd()<od and s.heat>0 and s.control>0)
reset('water','reinforcement',1)
local resist = a.resists.all or 0
cast = C.begin(a,1,nil)
ck('ward_effect',cast and a:hasEffect(a.EFF_MAGECRAFT_WARD) and (a.resists.all or 0)>resist)
reset('fire','reinforcement',1)
local power = a.combat_spellpower or 0
cast = C.begin(a,1,nil)
ck('reinforcement_effect',cast and a:hasEffect(a.EFF_MAGECRAFT_REINFORCED) and (a.combat_spellpower or 0)>power)
reset('fire','interference',1)
od = a:getOd()
cast = C.begin(a,1,nil,{tx=-1,ty=-1})
ck('invalid_bounds_no_payment',not cast and a:getOd()==od and not s.pending and s.heat==0 and s.control==0)
cast = C.begin(a,1,nil,{tx=4,ty=4})
ck('empty_bolt_no_payment',not cast and a:getOd()==od)
cast = C.begin(a,1,nil,{tx=11,ty=11})
ck('out_of_range_no_payment',not cast and a:getOd()==od)
reset('water','reinforcement',3)
cast = C.begin(a,1,nil)
od = a:getOd()
local pending = S.ensure(a).pending
ck('chant_pending',cast and pending and a:hasEffect(a.EFF_MAGECRAFT_CHANTING))
local duplicate = C.begin(a,1,nil)
ck('duplicate_rejected_no_payment',not duplicate and a:getOd()==od and S.ensure(a).pending and S.ensure(a).pending.remaining==pending.remaining)
S.setSigil(a,1,{element='fire',system='reinforcement',verses=1})
ck('recipe_snapshot',S.ensure(a).pending and S.ensure(a).pending.recipe.element=='water' and S.ensure(a).pending.recipe.verses==3)
complete()
ck('snapshot_resolves_original',not S.ensure(a).pending and a:hasEffect(a.EFF_MAGECRAFT_WARD) and not a:hasEffect(a.EFF_MAGECRAFT_REINFORCED) and not a:hasEffect(a.EFF_MAGECRAFT_CHANTING))
reset('water','reinforcement',3)
C.begin(a,1,nil) od = a:getOd()
a:move(3,4,true)
ck('real_move_interrupts_no_refund',a.x==3 and a.y==4 and not S.ensure(a).pending and not a:hasEffect(a.EFF_MAGECRAFT_CHANTING) and a:getOd()==od)
reset('water','reinforcement',3)
C.begin(a,1,nil) od = a:getOd() life = a.life
a:takeHit(3,d)
ck('real_damage_interrupts_no_refund',a.life<life and not S.ensure(a).pending and not a:hasEffect(a.EFF_MAGECRAFT_CHANTING) and a:getOd()==od)
reset('water','reinforcement',3)
C.begin(a,1,nil)
od = a:getOd()
a:removeEffect(a.EFF_MAGECRAFT_CHANTING)
complete()
ck('dispel_cancels_no_resolution',not S.ensure(a).pending and not a:hasEffect(a.EFF_MAGECRAFT_WARD) and a:getOd()==od and S.ensure(a).control==0)
reset('water','reinforcement',3)
C.begin(a,1,nil)
local remaining = S.ensure(a).pending.remaining
a:actBase()
ck('real_actbase_advances_chant',S.ensure(a).pending and S.ensure(a).pending.remaining==remaining-1)
complete()
reset('water','reinforcement',1)
s.heat = 99 life = a.life od = a:getOd()
local severe = lib.formula.evaluate(S.profile(a),s.sigils[1],{heat=s.heat})
local cold = lib.formula.evaluate(S.profile(a),s.sigils[1],{heat=0})
cast = C.begin(a,1,nil)
ck('severe_heat_extra_cost_delay',cast and S.ensure(a).pending and od-a:getOd()==severe.od_cost and severe.od_cost>cold.od_cost)
complete()
ck('severe_heat_damage_and_completion',a.life<life and not S.ensure(a).pending and a:hasEffect(a.EFF_MAGECRAFT_WARD))
ck('control_grows_on_completion',S.ensure(a).control>0)
end,debug.traceback)
game.level, game.zone.wilderness = oldlevel, oldwild
if not ok then all=false print('[PROBE.MAGECRAFT_SELFTEST] exception = FAIL ' .. tostring(err):gsub('[\128-\255]','?')) end
print(('[PROBE.MAGECRAFT_SELFTEST] overall = %s checks=%d'):format(all and 'PASS' or 'FAIL',count))
assert(all, "MAGECRAFT.TEST failed; inspect FAIL checks above")
