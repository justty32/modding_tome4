local Map = require "engine.Map"
local DamageType = require "engine.DamageType"
local Formula = dofile("/data-magecraft/lib/formula.lua")
local State = dofile("/data-magecraft/lib/state.lua")
local Resolver = dofile("/data-magecraft/lib/resolver.lua")
local Visuals = dofile("/data-magecraft/lib/visuals.lua")
local M = {}

local function profile(actor)
	return State.profile(actor)
end

local function evaluate(actor, recipe, heat)
	local s = State.ensure(actor)
	return Formula.evaluate(profile(actor), recipe, { heat = heat == nil and s.heat or heat })
end

local function targetFor(actor, result, talent, options)
	options = options or {}
	if result.effect.targeting == "self" then return actor.x, actor.y end
	if options.tx and options.ty then return options.tx, options.ty end
	local kind = result.effect.targeting == "ball" and "ball" or "bolt"
	return actor:getTarget{ type = kind, range = result.range, radius = result.radius, talent = talent }
end

local function projection(result, talent)
	return { type = result.effect.targeting == "ball" and "ball" or "bolt",
		range = result.range, radius = result.radius, talent = talent,
		selffire = false, friendlyfire = false }
end

-- canProject returns the first intercepted grid, not necessarily the selected
-- grid (engine/interface/ActorProject.lua:286-343). Validate before paying Od.
local function validateTarget(actor, result, tx, ty)
	if not game or not game.level or not game.level.map or actor.dead then return false, "場景無效" end
	if type(tx) ~= "number" or type(ty) ~= "number" or tx ~= math.floor(tx) or ty ~= math.floor(ty)
		or not game.level.map:isBound(tx, ty) then return false, "目標無效" end
	if result.effect.targeting == "self" then
		return tx == actor.x and ty == actor.y, "自身目標已改變"
	end
	if core.fov.distance(actor.x, actor.y, tx, ty) > result.range then return false, "超出射程" end
	local tg = projection(result)
	local reachable, px, py = actor:canProject(tg, tx, ty)
	if result.effect.targeting == "bolt" then
		local selected = game.level.map(tx, ty, Map.ACTOR)
		if not selected or selected.dead or selected == actor then return false, "目標已消失" end
		local hit = px and py and game.level.map(px, py, Map.ACTOR)
		if not hit or hit.dead or hit == actor then return false, "投射路徑被阻擋" end
		if actor:reactionToward(hit) >= 0 then return false, "投射路徑沒有敵對目標" end
	elseif not reachable then return false, "投射路徑被阻擋" end
	return true
end

local function finish(actor, result)
	local s = State.ensure(actor)
	s.heat = s.heat + result.heat
end

function M.resolve(actor, cast)
	if not cast or not game or not game.level or actor.dead then return false, "invalid scene" end
	local result = evaluate(actor, cast.recipe, cast.heat)
	if not result.valid then return false, result.warnings[1] end
	if cast.zone and (not game.zone or game.zone.short_name ~= cast.zone) then return false, "zone changed" end
	if cast.level and game.level.level ~= cast.level then return false, "level changed" end
	local tx, ty = cast.tx, cast.ty
 result.center_x, result.center_y = tx, ty
	local legal, why = validateTarget(actor, result, tx, ty)
	if not legal then return false, why end
 local ready, reason = Resolver.canResolve(actor,result,cast.recipe,tx,ty)
 if not ready then return false,reason end
	local supported = result.effect.kind == "ward" or result.effect.kind == "reinforcement" or result.effect.kind == "transmutation" or result.effect.kind == "familiar"
 if supported then
  local ok, reason = Resolver.support(actor, result, cast.recipe, tx, ty)
  if not ok then return false, reason end
 else
  if result.effect.targeting == "bolt" then
   local _, px, py = actor:canProject(projection(result),tx,ty)
   Visuals.trace(actor,cast.recipe.element,px or tx,py or ty)
  else Visuals.emit(actor,result.effect.rider=="pull" and "pull" or "burst",cast.recipe.element,tx,ty,{radius=result.radius,silent=true}) end
		local tg, damage_state, hit_actors = projection(result), {}, {}
 local pen = result.penetration and result.penetration > 0 and actor:addTemporaryValue("resists_pen", {all=result.penetration})
 local projected, project_error = pcall(function()
		-- The engine filters self/friendly fire and calls this for each actual
		-- projected grid. Keep damage and rider on that same actor, including
		-- an intercepted bolt or every actor within a burst.
		actor:project(tg, tx, ty, function(px, py)
			local target = game.level.map(px, py, Map.ACTOR)
			-- Knockback can move an actor into a grid still awaiting projection.
			if target and hit_actors[target] then return end
			if target then
    if target == actor or actor:reactionToward(target) >= 0 then return end
    hit_actors[target] = true
    Visuals.emit(actor,"hit",cast.recipe.element,px,py,{silent=true})
    result.effective = true
    result.hit_hostiles = (result.hit_hostiles or 0) + 1
   end
			DamageType:get(DamageType[result.damage_type]).projector(actor, px, py,
				DamageType[result.damage_type], result.power, damage_state)
			Resolver.rider(actor, target, result, cast.recipe)
		end)
 end)
 if pen then actor:removeTemporaryValue("resists_pen",pen) end
 if not projected then error(project_error) end
	end
	finish(actor, result)
 if _G.__magecraft and _G.__magecraft.progression then _G.__magecraft.progression.recordCast(actor,cast.recipe,result) end
	return true, result
end

function M.begin(actor, slot, talent, options)
	local s = State.ensure(actor)
	if not s.opened then return false end
	if game and game.zone and game.zone.wilderness then
		game.logPlayer(actor, "荒野旅行中無法施展術式；請先進入區域。")
		return false
	end
	if s.pending then game.logPlayer(actor, "你已在詠唱另一個術式。") return false end
	local recipe = s.sigils[slot]
	if not recipe then game.logPlayer(actor, "這個刻印槽尚未寫入術式。") return false end
	local result = evaluate(actor, recipe)
	if not result.valid then game.logPlayer(actor, result.warnings[1]) return false end
	local tx, ty = targetFor(actor, result, talent, options)
	if not tx then return nil end
	local legal, why = validateTarget(actor, result, tx, ty)
	if not legal then game.logPlayer(actor, why) return false end
 local ready, reason = Resolver.canResolve(actor, result, recipe, tx, ty)
 if not ready then game.logPlayer(actor, reason) return false end
	if actor:getOd() < result.od_cost then game.logPlayer(actor, "Od 不足。") return false end
	actor:incOd(-result.od_cost)
 Visuals.emit(actor,"cast",recipe.element,actor.x,actor.y,{radius=.7})
 local commanded = s.summoning and s.summoning.next_cast
 if commanded then s.summoning.next_cast = nil end
	local cast = {
		slot = slot, recipe = { element = recipe.element, system = recipe.system, verses = recipe.verses },
		tx = tx, ty = ty, heat = s.heat,
		zone = game and game.zone and game.zone.short_name,
		level = game and game.level and game.level.level,
		requires_actor = result.effect.targeting == "bolt",
	}
	if commanded or result.cast_turns <= 1 then
  local ok, reason = M.resolve(actor, cast)
  if not ok then actor:incOd(result.od_cost); if commanded then s.summoning.next_cast=true end end
  return ok, reason
 end
	cast.remaining = result.cast_turns
	s.pending = cast
	actor:setEffect(actor.EFF_MAGECRAFT_CHANTING, result.cast_turns + 1, {})
	game.logPlayer(actor, "%s開始詠唱（%d 回合）。", result.name, result.cast_turns)
	return true
end

function M.interrupt(actor, reason)
	local s = State.ensure(actor)
	if not s.pending then return false end
	local interrupted_element=s.pending.recipe.element
 s.pending = nil
 Visuals.emit(actor,"interrupt",interrupted_element,actor.x,actor.y,{silent=true})
	if actor.EFF_MAGECRAFT_CHANTING then actor:removeEffect(actor.EFF_MAGECRAFT_CHANTING) end
	if game and game.logPlayer then game.logPlayer(actor, "詠唱因%s中斷；Od 不會退還。", reason) end
	return true
end

function M.tick(actor)
	local s = State.ensure(actor)
 Resolver.tickField(actor)
	-- Rest start/check can run without spending a turn. Only a completed
	-- resting step earns recovery (engine/interface/PlayerRest.lua:72-85).
	if actor.resting and (actor.resting.cnt or 0) > 0 then
		s.heat = 0
		actor:incOd(math.max(1, math.ceil(actor:getMaxOd() / 10)))
	else
		local _, severe = Formula.heatThresholds(profile(actor))
		if s.heat >= severe and not actor.__magecraft_backlash then
			actor.__magecraft_backlash = true
			actor:takeHit(math.max(1, math.ceil(actor.max_life * 0.01)), actor)
			actor.__magecraft_backlash = nil
		end
		if s.heat > 0 then s.heat = s.heat - 1 end
	end
	local cast = s.pending
	if not cast then return end
	if actor.dead then M.interrupt(actor, "死亡") return end
	if not game or not game.level or (cast.zone and (not game.zone or game.zone.short_name ~= cast.zone))
		or (cast.level and game.level.level ~= cast.level) then
		M.interrupt(actor, "離開原本區域")
		return
	end
	cast.remaining = cast.remaining - 1
	if cast.remaining > 0 then return end
	s.pending = nil
	if actor.EFF_MAGECRAFT_CHANTING then actor:removeEffect(actor.EFF_MAGECRAFT_CHANTING) end
	local ok, why = M.resolve(actor, cast)
	if not ok and game and game.logPlayer then game.logPlayer(actor, "術式失敗：%s", why or "unknown") end
end

return M
