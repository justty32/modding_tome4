local Map = require "engine.Map"
local DamageType = require "engine.DamageType"
local Formula = dofile("/data-magecraft/lib/formula.lua")
local State = dofile("/data-magecraft/lib/state.lua")
local M = {}

local function profile(actor)
	local s = State.ensure(actor)
	return { circuits = s.circuits, affinity = s.affinity, control = s.control }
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

local function finish(actor, result)
	local s = State.ensure(actor)
	s.heat = s.heat + result.heat
	s.control = math.min(100, s.control + math.max(1, math.floor(5 * (1 - s.control / 125))))
	if (result.self_damage or 0) > 0 then
		actor.__magecraft_backlash = true
		actor:takeHit(result.self_damage, actor)
		actor.__magecraft_backlash = nil
	end
end

local function applyRider(actor, target, result, recipe)
	if not target or target.dead then return end
	local rider = result.effect.rider
	if rider == "burn" or rider == "flame_blade" then
		target:setEffect(target.EFF_MAGECRAFT_SCORCHED, 2 + recipe.verses,
			{ power = math.max(2, math.floor(result.power / 8)), src = actor })
	elseif rider == "slow" then
		target:setEffect(target.EFF_MAGECRAFT_SLOWED, 2 + recipe.verses, { slow = 0.1 + recipe.verses * 0.05 })
	elseif rider == "mist" then
		target:setEffect(target.EFF_MAGECRAFT_MISTED, 2 + recipe.verses, { power = 5 + recipe.verses * 3 })
	elseif rider == "knockback" and target.knockback then
		target:knockback(actor.x, actor.y, recipe.verses)
	end
end

function M.resolve(actor, cast)
	if not cast or not game or not game.level or actor.dead then return false, "invalid scene" end
	local result = evaluate(actor, cast.recipe, cast.heat)
	if not result.valid then return false, result.warnings[1] end
	if cast.zone and (not game.zone or game.zone.short_name ~= cast.zone) then return false, "zone changed" end
	if cast.level and game.level.level ~= cast.level then return false, "level changed" end
	local tx, ty = cast.tx, cast.ty
	if not tx or not ty or not game.level.map:isBound(tx, ty) then return false, "target vanished" end
	local target = game.level.map(tx, ty, Map.ACTOR)
	if cast.requires_actor and (not target or target.dead) then return false, "target vanished" end
	if result.effect.kind == "ward" then
		actor:setEffect(actor.EFF_MAGECRAFT_WARD, 3 + cast.recipe.verses,
			{ power = math.max(8, math.floor(result.power / 4)) })
	elseif result.effect.kind == "reinforcement" then
		actor:setEffect(actor.EFF_MAGECRAFT_REINFORCED, 3 + cast.recipe.verses,
			{ power = math.max(8, math.floor(result.power / 4)) })
	else
		local tg = { type = result.effect.kind == "burst" and "ball" or "bolt",
			range = result.range, radius = result.radius }
		actor:project(tg, tx, ty, DamageType[result.damage_type], result.power)
		applyRider(actor, target, result, cast.recipe)
	end
	finish(actor, result)
	return true, result
end

function M.begin(actor, slot, talent, options)
	local s = State.ensure(actor)
	if not s.opened then return false end
	if s.pending then game.logPlayer(actor, "你已在詠唱另一個術式。") return false end
	local recipe = s.sigils[slot]
	if not recipe then game.logPlayer(actor, "這個刻印槽尚未寫入術式。") return false end
	local result = evaluate(actor, recipe)
	if not result.valid then game.logPlayer(actor, result.warnings[1]) return false end
	local tx, ty = targetFor(actor, result, talent, options)
	if not tx then return nil end
	if actor:getOd() < result.od_cost then game.logPlayer(actor, "Od 不足。") return false end
	actor:incOd(-result.od_cost)
	local cast = {
		slot = slot, recipe = { element = recipe.element, system = recipe.system, verses = recipe.verses },
		tx = tx, ty = ty, heat = s.heat,
		zone = game and game.zone and game.zone.short_name,
		level = game and game.level and game.level.level,
		requires_actor = result.effect.targeting == "bolt",
	}
	if result.cast_turns <= 1 then return M.resolve(actor, cast) end
	cast.remaining = result.cast_turns - 1
	s.pending = cast
	actor:setEffect(actor.EFF_MAGECRAFT_CHANTING, result.cast_turns + 1, {})
	game.logPlayer(actor, "%s開始詠唱（%d 回合）。", result.name, result.cast_turns)
	return true
end

function M.interrupt(actor, reason)
	local s = State.ensure(actor)
	if not s.pending then return false end
	s.pending = nil
	if actor.EFF_MAGECRAFT_CHANTING then actor:removeEffect(actor.EFF_MAGECRAFT_CHANTING) end
	if game and game.logPlayer then game.logPlayer(actor, "詠唱因%s中斷；Od 不會退還。", reason) end
	return true
end

function M.tick(actor)
	local s = State.ensure(actor)
	if s.heat > 0 then s.heat = s.heat - 1 end
	local cast = s.pending
	if not cast then return end
	cast.remaining = cast.remaining - 1
	if cast.remaining > 0 then return end
	s.pending = nil
	if actor.EFF_MAGECRAFT_CHANTING then actor:removeEffect(actor.EFF_MAGECRAFT_CHANTING) end
	local ok, why = M.resolve(actor, cast)
	if not ok and game and game.logPlayer then game.logPlayer(actor, "術式失敗：%s", why or "unknown") end
end

return M
