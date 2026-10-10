local Map = require "engine.Map"
local DamageType = require "engine.DamageType"
local Visuals = dofile("/data-magecraft/lib/visuals.lua")
local M = {}
function M.duration(result, recipe) return math.max(1, 3 + recipe.verses + (result.duration_bonus or 0)) end
function M.cleanse(actor, count)
 local effects = {}
 for id in pairs(actor.tmp or {}) do
  local def = actor.tempeffect_def[id]
  if def and def.status == "detrimental" and def.type ~= "other" then effects[#effects+1] = id end
 end
 table.sort(effects)
 local removed=0
 for i=1,math.min(count,#effects) do
  actor:removeEffect(effects[i])
  if not actor:hasEffect(effects[i]) then removed=removed+1 end
 end
 return removed
end
function M.canResolve(actor,result,recipe,tx,ty)
 local rider = result.effect.rider
 if result.effect.kind == "familiar" then return dofile("/data-magecraft/lib/summoning.lua").canResolve(actor,result,recipe) end
 if rider == "cooling" and (actor.magecraft.heat or 0) <= 0 then return false,"回路尚未累積可轉換的熱量。" end
 if rider == "repair" and actor.life >= actor.max_life then return false,"生命已滿，無須修復。" end
 if rider == "blink" and (actor:attr("encased_in_ice") or actor:attr("cant_teleport") or actor:hasEffect(actor.EFF_DIMENSIONAL_ANCHOR) or game.level.map.attrs(tx,ty,"no_teleport") or (game.level.data.no_teleport_south and ty > actor.y)) then return false,"空間錨定阻止轉移。" end
 if rider == "blink" and (game.level.map(tx,ty,Map.ACTOR) or game.level.map:checkAllEntities(tx,ty,"block_move",actor)) then return false,"轉移落點不可通行。" end
 return true
end
function M.rider(actor,target,result,recipe)
 if not target or target.dead then return end
 local rider,dur = result.effect.rider,M.duration(result,recipe)-1
 dur = math.max(1,dur)
 if rider == "burn" or rider == "conflagration" then target:setEffect(target.EFF_MAGECRAFT_SCORCHED,dur,{power=math.max(2,math.floor(result.power/8)),src=actor})
 elseif rider == "slow" and target:canBe("slow") then target:setEffect(target.EFF_MAGECRAFT_SLOWED,dur,{slow=0.1+recipe.verses*0.05})
 elseif rider == "mist" then target:setEffect(target.EFF_MAGECRAFT_MISTED,dur,{power=5+recipe.verses*3})
 elseif rider == "knockback" and target:canBe("knockback") then target:knockback(actor.x,actor.y,recipe.verses)
 elseif rider == "pull" and target:canBe("knockback") then target:pull(result.center_x or actor.x,result.center_y or actor.y,recipe.verses)
 elseif rider == "disarm" and target:canBe("disarm") then target:setEffect(target.EFF_DISARMED,dur,{})
 elseif rider == "pin" and target:canBe("pin") then target:setEffect(target.EFF_PINNED,dur,{})
 elseif rider == "disrupt" and target:canBe("silence") then target:setEffect(target.EFF_SILENCED,math.min(3,dur),{})
 elseif rider == "weaken" then target:setEffect(target.EFF_MAGECRAFT_WEAKENED,dur,{power=math.min(35,10+recipe.verses*5)}) end
end
function M.checkField(actor)
 local f=actor.magecraft and actor.magecraft.field
 if not f then return end
 if not game or not game.level or not game.zone or game.zone.short_name~=f.zone or game.level.level~=f.level or core.fov.distance(actor.x,actor.y,f.x,f.y)>f.radius then
  actor:removeEffect(actor.EFF_MAGECRAFT_SPELLGUARD)
  actor:removeEffect(actor.EFF_MAGECRAFT_PHASE)
 end
end
function M.tickField(actor)
 local f=actor.magecraft and actor.magecraft.field
 if not f then return end
 if f.remaining <= 0 or not game or not game.zone or game.zone.short_name~=f.zone or not game.level or game.level.level~=f.level then
  Visuals.removeGround(actor.magecraft_field_visual)
  actor.magecraft_field_visual=nil
  actor:removeEffect(actor.EFF_MAGECRAFT_SPELLGUARD)
  actor:removeEffect(actor.EFF_MAGECRAFT_PHASE)
  actor.magecraft.field=nil
  return
 end
 local inside = game and game.level and game.zone and game.zone.short_name==f.zone and game.level.level==f.level and core.fov.distance(actor.x,actor.y,f.x,f.y)<=f.radius
 actor:removeEffect(actor.EFF_MAGECRAFT_SPELLGUARD)
 actor:removeEffect(actor.EFF_MAGECRAFT_PHASE)
 if inside and f.remaining>0 then
  local id=f.rider=="phase" and actor.EFF_MAGECRAFT_PHASE or actor.EFF_MAGECRAFT_SPELLGUARD
  actor:setEffect(id,2,{power=f.power})
 end
 f.remaining=f.remaining-1

end
-- Real hostile presence is required for support research. Scan actors, not FOV
-- caches, then respect sight/LOS (mod/class/Actor.lua:7491,7525).
function M.threatened(actor)
 if not game or not game.level or not game.level.map then return false end
 local map=game.level.map
 for x=actor.x-6,actor.x+6 do for y=actor.y-6,actor.y+6 do
  if map:isBound(x,y) and core.fov.distance(actor.x,actor.y,x,y)<=6 then
   local enemy=map(x,y,Map.ACTOR)
   if enemy and enemy~=actor and not enemy.dead and actor:reactionToward(enemy)<0
    and actor:canSee(enemy) and actor:hasLOS(x,y) then return true end
  end
 end end
 return false
end
function M.support(actor,result,recipe,tx,ty)
 local kind,rider,dur=result.effect.kind,result.effect.rider,M.duration(result,recipe)
 local power=math.max(8,math.floor(result.power/4))
 local threatened=M.threatened(actor)
 local effective=false
 if kind=="familiar" then return dofile("/data-magecraft/lib/summoning.lua").resolve(actor,result,recipe) end
 if kind=="ward" and recipe.system=="ward" then
  effective=not actor.magecraft.field or actor.magecraft.field.remaining<=0 or actor.magecraft.field.rider~=rider
  if actor.magecraft_field_visual then Visuals.removeGround(actor.magecraft_field_visual) end
  actor.magecraft.field={x=actor.x,y=actor.y,zone=game.zone.short_name,level=game.level.level,radius=result.radius or 2,remaining=dur,power=math.min(40,power),rider=rider}
  actor.magecraft_field_visual=Visuals.ground(actor,"field",recipe.element,actor.x,actor.y,result.radius or 2)
  M.tickField(actor)
  game.logPlayer(actor,"固定結界建立於 (%d, %d)，半徑 %d，維持 %d 回合；離開範圍失去效果。",actor.x,actor.y,result.radius or 2,dur)
 elseif kind=="ward" then
  Visuals.emit(actor,"field",recipe.element,actor.x,actor.y,{silent=true})
  effective=not actor:hasEffect(actor.EFF_MAGECRAFT_WARD)
  actor:setEffect(actor.EFF_MAGECRAFT_WARD,dur,{power=math.min(50,power)})
  if rider=="cleanse" then effective=M.cleanse(actor,recipe.verses)>0 or effective end
 elseif kind=="reinforcement" then
  Visuals.emit(actor,"cast",recipe.element,actor.x,actor.y,{silent=true})
  local id=rider=="flame_blade" and actor.EFF_MAGECRAFT_BLADE or rider=="haste" and actor.EFF_MAGECRAFT_HASTE or actor.EFF_MAGECRAFT_REINFORCED
  effective=not actor:hasEffect(id)
  if rider=="flame_blade" then actor:setEffect(actor.EFF_MAGECRAFT_BLADE,dur,{power=math.max(5,math.floor(result.power/3))})
  elseif rider=="haste" then actor:setEffect(actor.EFF_MAGECRAFT_HASTE,dur,{power=math.min(0.35,0.08+recipe.verses*0.05)})
  else actor:setEffect(actor.EFF_MAGECRAFT_REINFORCED,dur,{power=power}) end
 elseif kind=="transmutation" then
  if rider=="cooling" then
   local removed=math.min(actor.magecraft.heat,4+recipe.verses*4)
   actor.magecraft.heat=actor.magecraft.heat-removed
   Visuals.emit(actor,"heal",recipe.element,actor.x,actor.y,{silent=true})
   actor:incOd(math.min(math.floor(result.od_cost/2),removed*2))
   effective=removed>result.heat
  elseif rider=="repair" then
   local life=actor.life
   actor:heal(result.power*0.8,actor)
   Visuals.emit(actor,"heal",recipe.element,actor.x,actor.y)
   effective=actor.life>life
  elseif rider=="blink" then
   -- mod/class/Actor.lua:1631-1703 preserves teleport restrictions/callbacks.
   local ox,oy=actor.x,actor.y
   if not actor:teleportRandom(tx,ty,0) then return false,"空間轉移失敗。" end
   effective=actor.x~=ox or actor.y~=oy
   Visuals.emit(actor,"blink",recipe.element,ox,oy,{silent=true})
   Visuals.emit(actor,"blink",recipe.element,actor.x,actor.y)
  end
 else return false,"unhandled" end
 result.effective=threatened and effective
 return true
end
return M
