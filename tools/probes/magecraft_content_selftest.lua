-- Scratch only: validates real item uses, equipment modifiers, and enemy actions.
local lib=_G.__magecraft
local Map=require 'engine.Map'
local Actor=require 'mod.class.Actor'
local all,count=true,0
local function ck(name,ok) count=count+1 all=all and not not ok print(('[PROBE.MAGECRAFT_CONTENT] %s = %s'):format(name,ok and 'PASS' or 'FAIL')) end
local ok,err=xpcall(function()
game:changeLevel(1,'magecraft+academy')
local p=game.player
local function obj(id) return game.zone:makeEntityByName(game.level,'object',id) end
local store=game:getStore('MAGECRAFT_SUPPLIES')
store:loadup(game.level,game.zone)
ck('store_fixed_stock',#store:getInven('INVEN')>=7)
local state=lib.state.open(p)
local q,quality=state.circuits.quantity,state.circuits.quality
local gem=obj('MAGECRAFT_OD_GEM')
ck('gem_exists',gem and gem.use_simple)
lib.state.refill(p)
local ret=gem.use_simple.use(gem,p)
ck('full_gem_not_consumed',not ret.used and not ret.destroy)
p:incOd(-60)
local before=p:getOd()
p:addObject(p.INVEN_INVEN,gem)
local energy=p.energy.value
ret=gem:use(p,'use',p.INVEN_INVEN,#p:getInven('INVEN'))
ck('gem_spends_action',p.energy.value<energy)
p:removeObject(p.INVEN_INVEN,#p:getInven('INVEN'))
ck('safe_gem_recovers_45',ret.used and ret.destroy and p:getOd()==math.min(p:getMaxOd(),before+45))
local enemy=Actor.new{name='content target',type='humanoid',subtype='human',faction='enemies',level=1,max_life=5000,life=5000,combat={dam=1},no_drops=true}
enemy:move(p.x+1,p.y,true) game.level:addEntity(enemy)
p:resetCanSeeCache()
p:incOd(-45)
before=p:getOd()
ret=gem.use_simple.use(gem,p)
ck('enemy_blocks_gem',not ret.used and not ret.destroy and p:getOd()==before)
for _,pair in ipairs{{'MAGECRAFT_REAGENT','essence'},{'MAGECRAFT_CORE','core'},{'MAGECRAFT_CATALYST','catalyst'},{'MAGECRAFT_RESEARCH_GEM','gem'}} do
local material=obj(pair[1])
local prog=lib.progression.ensure(p)
local old=prog.materials[pair[2]] or 0
local used=material.use_simple.use(material,p)
ck('material_'..pair[2],used.used and used.destroy and lib.progression.ensure(p).materials[pair[2]]==old+1)
end
local body=p:getInven('BODY')
local oldbody=body[1] and p:takeoffObject(p.INVEN_BODY,1)
for _,entry in ipairs{{'MAGECRAFT_AMPLIFIER','magecraft_power_bonus',20},{'MAGECRAFT_ECONOMIZER','magecraft_od_discount',20},{'MAGECRAFT_STABILIZER','magecraft_heat_reduction',3}} do
local robe=obj(entry[1])
local recipe={element='fire',system='interference',verses=3}
local before_formula=lib.formula.evaluate(lib.state.profile(p),recipe,{heat=0})
local worn=p:wearObject(robe,true,false)
ck('equip_'..entry[1],worn and p[entry[2]]==entry[3])
local after_formula=lib.formula.evaluate(lib.state.profile(p),recipe,{heat=0})
if entry[1]=='MAGECRAFT_AMPLIFIER' then ck('amplifier_power',after_formula.power>before_formula.power) end
if entry[1]=='MAGECRAFT_ECONOMIZER' then ck('economizer_cost',after_formula.od_cost<before_formula.od_cost and after_formula.power<before_formula.power) end
if entry[1]=='MAGECRAFT_STABILIZER' then ck('stabilizer_heat',after_formula.heat==math.max(0,before_formula.heat-3) and after_formula.power<before_formula.power) end
lib.state.ensure(p)
ck('innate_'..entry[1],p.magecraft.circuits.quantity==q and p.magecraft.circuits.quality==quality)
p:takeoffObject(p.INVEN_BODY,1)
ck('remove_'..entry[1],not p[entry[2]] or p[entry[2]]==0)
end
if oldbody then p:wearObject(oldbody,true,false) end
local function use(id)
local t=enemy:getTalentFromId(enemy[id])
enemy.getTarget=function() return p.x,p.y end
return t.action(enemy,t)
end
lib.state.refill(p)
local od=p:getOd()
ck('drain_action',use('T_MAGECRAFT_DRAIN') and p:getOd()==od-15)
p.magecraft.pending={recipe={element='fire',system='interference',verses=2},slot=1,remaining=2,tx=enemy.x,ty=enemy.y}
ck('disrupt_cancels_chant',use('T_MAGECRAFT_DISRUPT') and not p.magecraft.pending)
p.magecraft.pending={recipe={element='fire',system='interference',verses=2},slot=1,remaining=2,tx=enemy.x,ty=enemy.y}
enemy.combat_spellpower=300
ck('silence_action_cancels_chant',use('T_MAGECRAFT_SILENCE') and not p.magecraft.pending)
local life=p.life
ck('blast_telegraphs_without_damage',use('T_MAGECRAFT_ERUPTION') and enemy.magecraft_blast and p.life==life)
local guard=game.zone:makeEntityByName(game.level,'actor','MAGECRAFT_GUARDIAN_2')
if guard then guard:forceLevelup(5) end
ck('guardian_autolevel',guard and guard.level>=5)
ck('guardian_equipped',guard and guard:getInven('MAINHAND')[1]~=nil)
ck('guardian_real_loot',guard and #guard:getInven('INVEN')>=3)
if guard then
 guard:move(enemy.x,enemy.y+1,true) game.level:addEntity(guard)
 guard.magecraft_blast={x=p.x,y=p.y,turn=game.turn-1}
 guard:on_act()
 ck('blast_detonates',not guard.magecraft_blast and p.life<life)
local px,py=p.x,p.y
local prior=p.life
guard.magecraft_blast={x=px,y=py,turn=game.turn-1}
p:move(px+3,py,true)
guard:on_act()
ck('blast_dodge_by_moving',p.life==prior)
p:move(px,py,true)
 game.level:removeEntity(guard)
end
if lib.visuals then lib.visuals.removeGround(enemy.magecraft_blast_marker) end
enemy.magecraft_blast_marker=nil enemy.magecraft_blast=nil
game.level:removeEntity(enemy)
end,debug.traceback)
if not ok then all=false print('[PROBE.MAGECRAFT_CONTENT] error = '..tostring(err)) end
print(('[PROBE.MAGECRAFT_CONTENT] overall = %s count=%d'):format(all and 'PASS' or 'FAIL',count))
