-- Destructive scratch-only journey. Requires a naturally unopened fresh character.
-- Drives native movement, CHANGE_LEVEL, Chat, Store, inventory, dialogs and talents.
-- Fixture grants: 5000 gold, research materials after real combat, action energy.
-- Does not grant kills/casts, change innate rolls, directly open circuits, or use die().
-- Synchronous console execution does not run the global AI scheduler: this is an
-- end-to-end interface/mechanics journey, not an unattended difficulty/balance test.
local lib,p,Map=_G.__magecraft,game.player,require 'engine.Map'
local count,all=0,true
local initial={} for _,d in ipairs(game.dialogs) do initial[d]=true end
local function ck(name,ok) count=count+1 all=all and not not ok print(('[PROBE.MAGECRAFT_JOURNEY] %s = %s'):format(name,ok and 'PASS' or 'FAIL')) assert(ok,name) end
local function closeDialogs() local ds={} for _,d in ipairs(game.dialogs) do if not initial[d] then ds[#ds+1]=d end end for _,d in ipairs(ds) do game:unregisterDialog(d) end end
local function path(tx,ty)
 local map=game.level.map local queue,head,prev={{p.x,p.y}},1,{} prev[p.x..':'..p.y]=false
 while queue[head] do
  local n=queue[head] head=head+1 local x,y=n[1],n[2]
  if x==tx and y==ty then local route={} while n do table.insert(route,1,n) n=prev[n[1]..':'..n[2]] end return route end
  for _,d in ipairs{{1,0},{-1,0},{0,1},{0,-1}} do
   local nx,ny=x+d[1],y+d[2] local k=nx..':'..ny
   if map:isBound(nx,ny) and prev[k]==nil and not map:checkAllEntities(nx,ny,'block_move',p) and not map(nx,ny,Map.ACTOR) then prev[k]=n queue[#queue+1]={nx,ny} end
  end
 end
end
local function walk(x,y)
 local route=assert(path(x,y),'no walking route')
 for i=2,#route do p.energy.value=game.energy_to_act p:move(route[i][1],route[i][2]) assert(p.x==route[i][1] and p.y==route[i][2],'movement failed') if not game.zone.wilderness then p:actBase() end end
 p:resetCanSeeCache() p:playerFOV()
end
local function exitTo(x,y)
 walk(x,y) p.energy.value=game.energy_to_act game.key:triggerVirtual('CHANGE_LEVEL') closeDialogs()
end
local function adjacent(e)
 local best
 for _,d in ipairs{{1,0},{-1,0},{0,1},{0,-1}} do local r=path(e.x+d[1],e.y+d[2]) if r and (not best or #r<#best) then best=r end end
 assert(best,'actor inaccessible') local t=best[#best] walk(t[1],t[2])
end
local function npc(id)
 for _,e in pairs(game.level.entities) do if e.can_talk=='magecraft+'..id then return e end end error('missing service '..id)
end
local function chat(id)
 local n=npc(id) adjacent(n) return require('engine.Chat').new(n.can_talk,n,p):invoke()
end
local function yes()
 local d=game.dialogs[#game.dialogs] assert(d and d.uis and d.uis[2] and d.uis[2].ui.fct,'confirmation missing') d.uis[2].ui.fct()
end
local function purchase(store,item)
 store:setFocus(store.c_store) store:use(item)
 local d=game.dialogs[#game.dialogs] if d.okclick then d:okclick() end
 yes()
end
local function configure(recipes)
 for slot,r in ipairs(recipes) do
  local d=require('mod.dialogs.MagecraftSigilDialog').new(p,slot) game:registerDialog(d)
  d:selectPart('element',r[1]) d:selectPart('system',r[2]) d:selectPart('verses',1)
  p.energy.value=game.energy_to_act ck('sigil_confirm_'..r[1]..'_'..r[2],d:confirm())
 end
end
local function nearestEnemy()
 local best,dist
 for _,e in pairs(game.level.entities) do
  if e~=p and e.life and not e.dead and p:reactionToward(e)<0 then local d=core.fov.distance(p.x,p.y,e.x,e.y) if not dist or d<dist then best,dist=e,d end end
 end
 return best
end
local function gem()
 local inv=p:getInven('INVEN')
 for i,o in ipairs(inv) do
  if o.define_as=='MAGECRAFT_OD_GEM' or o.name==game.zone.object_list.MAGECRAFT_OD_GEM.name then
   p.energy.value=game.energy_to_act local before=p:getOd() local ret=o:use(p,'use',p.INVEN_INVEN,i)
   assert(ret and ret.used and p:getOd()>before,'Od supply failed')
   if ret.destroy then p:removeObject(p.INVEN_INVEN,i) end
   return
  end
 end
 error('no purchased Od gem')
end
local function cast(slot)
 local r=p.magecraft.sigils[slot] local result=lib.formula.evaluate(lib.state.profile(p),r,{heat=p.magecraft.heat})
 if p:getOd()<result.od_cost then walk(2,3) gem() end
 local enemy=assert(nearestEnemy(),'no genuine enemy for cast') adjacent(enemy)
 local before=enemy.life p.energy.value=game.energy_to_act
 local target=result.effect.targeting=='self' and nil or enemy
 local used=p:useTalent(p['T_MAGECRAFT_SIGIL_'..slot],nil,nil,nil,target,true,true)
 assert(used,'native useTalent failed')
 for i=1,10 do if not p.magecraft.pending then break end p:actBase() end
 ck('effective_cast_'..r.element..'_'..r.system,p.magecraft.progression.casts[r.element..':'..r.system..':1']==true)
 if result.effect.targeting~='self' then ck('spell_hits_real_enemy_'..r.element,enemy.dead or enemy.life<before) end
 walk(2,3)
end
local function killEnemy(e)
 for i=1,250 do
  if e.dead then return end
  adjacent(e) p.energy.value=game.energy_to_act p:attackTarget(e)
  p:actBase() if not e.dead then e:actBase() end
 end
 error('native melee did not kill enemy')
end
local function clearFloor()
 for i=1,20 do local e=nearestEnemy() if not e then return end killEnemy(e) end error('too many encounters')
end
local ok,err=xpcall(function()
 print('[PROBE.MAGECRAFT_JOURNEY] FIXTURE gold=5000 action_energy=per_action materials=after_real_combat; global_AI_scheduler=not_advanced')
 ck('fresh_unopened',not (p.magecraft and p.magecraft.opened))
 ck('natural_dungeon_entry',game.zone.short_name~='magecraft+academy' and not game.zone.wilderness and p.magecraft.progression.eligible)
 p:incMoney(5000)
 local ex,ey
 for x=0,game.level.map.w-1 do for y=0,game.level.map.h-1 do local g=game.level.map(x,y,Map.TERRAIN) if g and g.change_zone=='wilderness' and path(x,y) then ex,ey=x,y end end end
 assert(ex,'starting dungeon has no reachable wilderness exit') exitTo(ex,ey)
 ck('key_exit_initial_dungeon',game.zone.short_name=='wilderness')
 exitTo(29,17)
 ck('walk_world_and_key_enter_academy',game.zone.short_name=='magecraft+academy' and p.x==2 and p.y==9)
 local d=chat('mentor') d:use{answer=2} d=d.next_dialog or d ck('chat_origin_page',d.cur_id=='flow')
 local money=p.money d:use{answer=1} yes()
 ck('chat_confirm_paid_open',p.magecraft.opened and p.magecraft.origin=='flow' and p.money==money-60)
 closeDialogs()
 d=chat('supplier') d:use{answer=1}
 local store=game.dialogs[#game.dialogs] ck('supplier_real_store',store.c_store~=nil) store:setFocus(store.c_store)
 local item
 for _,row in ipairs(store.c_store.c_inven.list) do if row.object and row.object.wielder and row.object.wielder.magecraft_od_discount then item=row break end end
 assert(item,'economizer missing from store') local robe=item.object money=p.money purchase(store,item)
 ck('store_purchase_paid',p.money<money)
 closeDialogs()
 local inv=p:getInven('INVEN') local robeindex
 for i,o in ipairs(inv) do if o==robe then robeindex=i break end end
 ck('purchased_robe_in_inventory',robeindex~=nil)
 p:removeObject(p.INVEN_INVEN,robeindex)
 local wore,old=p:wearObject(robe,true,true) if type(wore)=='table' then p:addObject(p.INVEN_INVEN,wore) end
 ck('wear_purchased_robe',p:getInven('BODY')[1]==robe and p.magecraft_od_discount==20)
 d=chat('supplier') d:use{answer=1} store=game.dialogs[#game.dialogs]
 for purchase_index=1,4 do
  store:setFocus(store.c_store) local selected
  for _,row in ipairs(store.c_store.c_inven.list) do if row.object and row.object.use_simple and not row.object.magecraft_material then selected=row break end end
  if not selected then break end purchase(store,selected) store:generateList()
 end
 closeDialogs()
 configure{{'fire','interference'},{'water','reinforcement'},{'earth','reinforcement'}}
 exitTo(24,9) ck('key_enter_real_combat',game.zone.short_name=='magecraft+leyline' and game.level.level==1)
 cast(2) cast(3) cast(1)
 clearFloor() ck('first_floor_real_kills',p.magecraft.progression.kills>=7)
 exitTo(2,3) ck('key_return_for_research',game.zone.short_name=='magecraft+academy')
 configure{{'water','interference'},{'earth','interference'},{'fire','reinforcement'}}
 exitTo(24,9) exitTo(36,21) ck('key_descend_second_floor',game.level.level==2)
 cast(3) cast(1) cast(2)
 killEnemy(assert(nearestEnemy()))
 local prog=p.magecraft.progression local diversity=0 for _ in pairs(prog.casts) do diversity=diversity+1 end
 ck('real_research_requirements',diversity>=6 and prog.kills>=8)
 exitTo(2,3) exitTo(2,3)
 ck('return_academy_for_claim',game.zone.short_name=='magecraft+academy')
 print('[PROBE.MAGECRAFT_JOURNEY] FIXTURE grant materials essence=20 catalyst=2; kills_and_casts_untouched')
 lib.progression.addMaterial(p,'essence',20) lib.progression.addMaterial(p,'catalyst',2)
 d=chat('researcher') d:use{answer=1} local research=game.dialogs[#game.dialogs]
 money=p.money local essence=prog.materials.essence research:claim{id='contracts',name='contracts'} yes()
 ck('research_confirm_paid',prog.completed.contracts and p.money==money-80 and prog.materials.essence==essence-2)
 closeDialogs()
 d=chat('contractor') d:use{answer=1} local contract=game.dialogs[#game.dialogs] p.energy.value=game.energy_to_act contract.list.fct(contract.list.list[1])
 local c=lib.summoning.state(p)
 ck('contract_ui_summons',c.contract~=nil and c.reserved_od>0 and lib.summoning.find(p)~=nil)
 closeDialogs()
end,debug.traceback)
if not ok then all=false print('[PROBE.MAGECRAFT_JOURNEY] ERROR '..tostring(err)) end
print(('[PROBE.MAGECRAFT_JOURNEY] overall = %s (%d checks)'):format(all and 'PASS' or 'FAIL',count))
assert(all,'magecraft journey failed')
