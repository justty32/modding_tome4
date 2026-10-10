-- Scratch-only historical residue regression: real Player movement, native wall-clock expiry and return to view.
-- Never manually draw or remove the tested emitters before their assertions; normal Game display owns reclamation.
local lib,p=assert(_G.__magecraft),assert(game.player)
local Map,Actor=require 'engine.Map',require 'mod.class.Actor'
assert(not rawget(_G,'__magecraft_residue_running'),'residue probe already running')
_G.__magecraft_residue_running=true
local old={zone=game.zone.short_name,level=game.level.level,x=p.x,y=p.y,turn=game.turn,paused=game.paused,magecraft=table.clone(p.magecraft or {},true),od=p.od,max_od=p.max_od,min_od=p.min_od,energy=p.energy.value,invulnerable=p.invulnerable}
local passed,failed,steps=0,0,0
local finite,fixtures={},{ }
local map,target,started,away_time,buff_handle,buff_world_x,buff_world_y,field_handle,dead_handle,cross_handle,cross_map
local done=false
local function ck(name,value)
 if value then passed=passed+1 else failed=failed+1 end
 print('[PROBE.MAGECRAFT_RESIDUE] '..name..' = '..(value and 'PASS' or 'FAIL'))
end
local function inMap(m,h)
 if not h then return false end
 for _,v in ipairs(m.particles) do if h==v then return true end end
 return false
end
local function living(h) return h and h.ps and h.ps:isAlive() or false end
local function reset()
 for id in pairs(p.tmp) do local def=p.tempeffect_def[id] if def and def.name and def.name:find('^MAGECRAFT_') then p:removeEffect(id,true,true) end end
 if p.magecraft_field_visual then lib.visuals.removeGround(p.magecraft_field_visual) p.magecraft_field_visual=nil end
 if p.magecraft then p.magecraft.field=nil p.magecraft.pending=nil p.magecraft.heat=0 end
 lib.state.refill(p) p.energy.value=game.energy_to_act*10 p.talents_cd={}
end
local function cleanup()
 if done then return end done=true
 reset()
 for _,e in ipairs(fixtures) do for h in pairs(e.__particles or {}) do e:removeParticles(h) end end
 local ok,err=pcall(function() game:changeLevel(old.level,old.zone,{direct_switch=true}) p:move(old.x,old.y,true) end)
 p.magecraft=old.magecraft p.od=old.od p.max_od=old.max_od p.min_od=old.min_od p.energy.value=old.energy p.invulnerable=old.invulnerable
 game.turn,game.paused=old.turn,old.paused
 _G.__magecraft_residue_running=nil
 if not ok then ck('restore_origin',false) print('[PROBE.MAGECRAFT_RESIDUE] restore '..tostring(err):gsub('[\128-\255]','?')) end
end
local function finish()
 local elapsed=core.game.getTime()-started
 print(('[PROBE.MAGECRAFT_RESIDUE] evidence moves=%d elapsed_ms=%d'):format(steps,elapsed))
 cleanup()
 print(('[PROBE.MAGECRAFT_RESIDUE] overall = %s passed=%d failed=%d'):format(failed==0 and passed>=19 and 'PASS' or 'FAIL',passed,failed))
end
local function guard(fn)
 return function()
  if done then return end
  local ok,err=xpcall(fn,debug.traceback)
  if not ok then ck('exception',false) print('[PROBE.MAGECRAFT_RESIDUE] '..tostring(err):gsub('[\128-\255]','?')) cleanup() print('[PROBE.MAGECRAFT_RESIDUE] overall = FAIL exception') end
 end
end
local function later(seconds,fn) game:registerTimer(seconds,guard(fn)) end
local function step(x,y)
 p.energy.value=game.energy_to_act*10
 assert(p:move(x,y) and p.x==x and p.y==y,'real Player movement blocked')
 p:actBase() game.turn=game.turn+10 steps=steps+1
end
local function walk(tx,ty)
 local queue,head,seen={{p.x,p.y}},1,{[p.x..':'..p.y]=true}
 local prev={}
 while queue[head] do
  local n=queue[head] head=head+1
  if n[1]==tx and n[2]==ty then
   local route={n} local key=tx..':'..ty
   while prev[key] do n=prev[key] table.insert(route,1,n) key=n[1]..':'..n[2] end
   for i=2,#route do step(route[i][1],route[i][2]) end
   p:playerFOV() return
  end
  for _,d in ipairs{{1,0},{-1,0},{0,1},{0,-1}} do
   local x,y=n[1]+d[1],n[2]+d[2] local key=x..':'..y
   if map:isBound(x,y) and not seen[key] and not map:checkAllEntities(x,y,'block_move',p) and not map(x,y,Map.ACTOR) then seen[key]=true prev[key]=n queue[#queue+1]={x,y} end
  end
 end
 error('no traversable route')
end
local function cast(element,system,verses,t)
 reset()
 assert(lib.state.setSigil(p,1,{element=element,system=system,verses=verses or 1}))
 return p:useTalent(p.T_MAGECRAFT_SIGIL_1,nil,nil,nil,t or p,true,true)
end
local function checkFinite(label)
 local dead,removed=true,true
 for _,h in ipairs(finite) do
  local live,registered=living(h),inMap(map,h)
  dead=dead and not live removed=removed and not registered
  print(('[PROBE.MAGECRAFT_RESIDUE] %s kind=%s native_alive=%s registered=%s'):format(label,h.args.kind,tostring(live),tostring(registered)))
 end
 ck(label..'_native_expired',dead)
 ck(label..'_old_map_collection_empty',removed)
end
local afterCross,afterDeath,afterExpiry,afterMove,afterReturn,afterAway,leaveView
function afterCross()
 ck('crosslevel_field_native_stopped',not living(cross_handle) and cross_handle.ps==nil)
 ck('crosslevel_original_map_has_no_field',not inMap(cross_map,cross_handle) and not p.magecraft.field and not p.magecraft_field_visual and not p:hasEffect(p.EFF_MAGECRAFT_SPELLGUARD))
 finish()
end
function afterDeath()
 ck('death_original_map_has_no_field',not inMap(map,dead_handle) and dead_handle.ps==nil)
 assert(cast('ether','ward',1))
 cross_handle,cross_map=p.magecraft_field_visual,map
 ck('crosslevel_positive_live_field',living(cross_handle) and inMap(map,cross_handle))
 game:changeLevel(1,'magecraft+academy',{direct_switch=true})
 later(.2,afterCross)
end
function afterExpiry()
 ck('expired_ground_absent_without_manual_removal',not living(field_handle) and field_handle.ps==nil and not inMap(map,field_handle) and not p.magecraft.field and not p:hasEffect(p.EFF_MAGECRAFT_SPELLGUARD))
 local a=Actor.new{name='residue death owner',type='humanoid',subtype='human',faction='players',level=1,max_life=1000,life=1000,combat={dam=1},energy={value=10000},no_drops=true}
 a:move(8,6,true) game.level:addEntity(a) fixtures[#fixtures+1]=a
 lib.state.open(a,{rng=function(lo,hi) return hi end,affinity='ether'})
 local q=lib.progression.ensure(a) q.elements.ether=true q.systems.ward=true
 assert(lib.state.setSigil(a,1,{element='ether',system='ward',verses=1})) a:learnTalent(a.T_MAGECRAFT_SIGIL_1,true,1)
 assert(a:useTalent(a.T_MAGECRAFT_SIGIL_1,nil,nil,nil,a,true,true))
 dead_handle=a.magecraft_field_visual
 ck('death_positive_live_ground',living(dead_handle) and inMap(map,dead_handle))
 a:die()
 ck('true_actor_death_stops_ground',a.dead and dead_handle.ps==nil and not a.magecraft_field_visual)
 later(.2,afterDeath)
end
function afterMove()
 local wx,wy=p._mo:getWorldPos()
 ck('attached_buff_follows_native_actor_position',living(buff_handle) and p.__particles[buff_handle] and not inMap(map,buff_handle) and (wx~=buff_world_x or wy~=buff_world_y))
 for i=1,8 do p:actBase() game.turn=game.turn+10 end
 ck('buff_expiry_reclaims_actor_handle',not p:hasEffect(p.EFF_MAGECRAFT_REINFORCED) and not p.__particles[buff_handle] and buff_handle.ps==nil)
 assert(cast('water','reinforcement',2))
 local chanting=p:hasEffect(p.EFF_MAGECRAFT_CHANTING).visual
 ck('chant_positive_live_owned_only',living(chanting) and p.__particles[chanting] and not inMap(map,chanting))
 step(4,4)
 ck('true_move_interrupt_leaves_no_chant',not p.magecraft.pending and not p.__particles[chanting] and chanting.ps==nil and not inMap(map,chanting))
 assert(cast('ether','ward',1))
 field_handle=p.magecraft_field_visual
 local x,y=field_handle.x,field_handle.y
 step(5,5) step(6,6)
 ck('valid_fixed_ground_intentionally_stays_at_origin',living(field_handle) and inMap(map,field_handle) and field_handle.x==x and field_handle.y==y and (p.x~=x or p.y~=y) and p.magecraft.field and p.magecraft.field.remaining>0)
 ck('outside_fixed_ground_loses_actor_buff',not p:hasEffect(p.EFF_MAGECRAFT_SPELLGUARD))
 for i=1,5 do p:actBase() game.turn=game.turn+10 end
 later(.2,afterExpiry)
end
function afterReturn()
 checkFinite('returned_to_origin')
 assert(cast('fire','reinforcement',1))
 buff_handle=p:hasEffect(p.EFF_MAGECRAFT_REINFORCED).visual
 ck('buff_positive_live_actor_not_map',living(buff_handle) and p.__particles[buff_handle] and not inMap(map,buff_handle))
 buff_world_x,buff_world_y=p._mo:getWorldPos()
 step(4,3)
 later(.3,afterMove)
end
function afterAway()
 -- engine/Game.lua:196-219 timers count keyframes, so gate the wall-clock promise explicitly.
 local elapsed=core.game.getTime()-away_time
 if elapsed<3000 then later(.2,afterAway) return end
 print('[PROBE.MAGECRAFT_RESIDUE] outside_view_elapsed_ms='..elapsed)
 ck('away_waited_three_real_seconds',elapsed>=3000)
 checkFinite('outside_view')
 walk(3,3)
 ck('walked_back_into_original_fov',map.seens(3,3) and p.x==3 and p.y==3)
 later(.5,afterReturn)
end
function leaveView()
 ck('cast_hit_trace_native_alive_positive',#finite==3 and living(finite[1]) and living(finite[2]) and living(finite[3]))
 walk(36,21)
 later(.2,function()
  local outside=true for _,h in ipairs(finite) do outside=outside and not map.seens(h.x,h.y) and (h.x+h.radius<map.mx or h.y+h.radius<map.my or h.x-h.radius>=map.mx+map.viewport.mwidth or h.y-h.radius>=map.my+map.viewport.mheight) end
  ck('true_steps_leave_origin_fov_and_viewport',steps>=20 and outside)
  away_time=core.game.getTime()
  later(3,afterAway)
 end)
end
guard(function()
 started=core.game.getTime()
 game:changeLevel(1,'magecraft+leyline',{direct_switch=true})
 map=game.level.map
 local removals={} for _,a in pairs(game.level.entities) do if a~=p and a.life then removals[#removals+1]=a end end
 for _,a in ipairs(removals) do map(a.x,a.y,Map.ACTOR,nil) game.level:removeEntity(a,true) end
 p:move(3,3,true) p.invulnerable=1
 lib.state.open(p,{rng=function(lo,hi) return hi end,affinity='earth'})
 local q=lib.progression.ensure(p) q.elements.ether=true q.systems.ward=true q.max_verses=4
 p:learnTalent(p.T_MAGECRAFT_SIGIL_1,true,1)
 target=Actor.new{name='residue target',type='humanoid',subtype='human',faction='enemies',level=1,max_life=10000,life=10000,combat={dam=1},energy={value=0},no_drops=true}
 target:move(5,3,true) game.level:addEntity(target) fixtures[#fixtures+1]=target
 p:playerFOV()
 local before={} for _,h in ipairs(map.particles) do before[h]=true end
 ck('actual_talent_generates_damage',cast('fire','interference',1,target) and target.life<10000)
 for _,h in ipairs(map.particles) do if not before[h] and h.def and h.def:find('magecraft_',1,true)==1 and not h.args.loop then finite[#finite+1]=h end end
 local kinds={} for _,h in ipairs(finite) do kinds[h.args.kind]=true end
 ck('captured_real_cast_hit_trace',kinds.cast and kinds.hit and kinds.trace and #finite==3)
 print('[PROBE.MAGECRAFT_RESIDUE] scheduled real offscreen walk / wait / return; normal display owns particle cleanup')
 later(.2,leaveView)
end)()
