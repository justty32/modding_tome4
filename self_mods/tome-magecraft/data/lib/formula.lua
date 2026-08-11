-- Pure composition formula.  It accepts plain tables only: no actor, game, RNG,
-- or mutation.  Keep all v0.2 UI previews and v0.3 casts on this one evaluator.
local Schema = dofile("/data-magecraft/lib/schema.lua")
local M = {}

M.verses_to_turns = { [1] = 1, [2] = 2, [3] = 3 }
local scale = {
	[1] = { od_cost = 18, power = 42, heat = 1 },
	[2] = { od_cost = 42, power = 100, heat = 4 },
	[3] = { od_cost = 78, power = 210, heat = 9 },
}

-- Each pair has gameplay meaning independent of damage colour.  The resolver in
-- caster.lua can translate kind/rider/targeting into engine calls later.
local recipes = {
	fire = {
		interference = { kind = "bolt", rider = "burn", targeting = "bolt", range = 6, radius = 0, damage_type = "FIRE" },
		reinforcement = { kind = "reinforcement", rider = "fervor", targeting = "self", range = 0, radius = 0, damage_type = "FIRE" },
		projection = { kind = "bolt", rider = "flame_blade", targeting = "bolt", range = 5, radius = 0, damage_type = "FIRE" },
	},
	water = {
		interference = { kind = "bolt", rider = "slow", targeting = "bolt", range = 5, radius = 0, damage_type = "COLD" },
		reinforcement = { kind = "ward", rider = "cleanse", targeting = "self", range = 0, radius = 0, damage_type = "COLD" },
		projection = { kind = "burst", rider = "mist", targeting = "ball", range = 5, radius = 1, damage_type = "COLD" },
	},
	earth = {
		interference = { kind = "burst", rider = "knockback", targeting = "ball", range = 3, radius = 1, damage_type = "PHYSICAL" },
		reinforcement = { kind = "ward", rider = "stone_skin", targeting = "self", range = 0, radius = 0, damage_type = "PHYSICAL" },
		projection = { kind = "ward", rider = "barrier", targeting = "self", range = 0, radius = 1, damage_type = "PHYSICAL" },
	},
}

function M.why_invalid(recipe)
	if type(recipe) ~= "table" then return "recipe 必須是資料表" end
	if not Schema.validElement(recipe.element) then return "尚未開放的属性：" .. tostring(recipe.element) end
	if not Schema.validSystem(recipe.system) then return "尚未開放的系統：" .. tostring(recipe.system) end
	if not Schema.validVerses(recipe.verses) then return "節數必須是 1、2 或 3" end
	if not (recipes[recipe.element] and recipes[recipe.element][recipe.system]) then return "此組合尚無明確效果語意" end
	return nil
end

function M.valid(recipe) return M.why_invalid(recipe) == nil end

local labels = { fire = "火", water = "水", earth = "地", interference = "干渉", reinforcement = "強化", projection = "投影" }
function M.name(recipe)
	return (recipe.verses == 1 and "単節" or tostring(recipe.verses) .. "節")
		.. "・" .. labels[recipe.element] .. "・" .. labels[recipe.system]
end

function M.evaluate(profile, recipe, context)
	local reason = M.why_invalid(recipe)
	if reason then return { valid = false, warnings = { reason } } end
	local row, effect = scale[recipe.verses], recipes[recipe.element][recipe.system]
	profile, context = profile or {}, context or {}
	local circuits = type(profile.circuits) == "table" and profile.circuits or {}
	local quality = math.max(1, math.min(5, math.floor(tonumber(circuits.quality) or 1)))
	local current_heat = math.max(0, math.floor(tonumber(context.heat) or 0))
	local warm_at, severe_at = 10 + quality * 2, 20 + quality * 3
	local zone, od_cost, cast_turns, self_damage, warnings = "cold", row.od_cost, M.verses_to_turns[recipe.verses], 0, {}
	if current_heat >= severe_at then
		zone, od_cost, cast_turns = "severe", math.ceil(od_cost * 1.5), cast_turns + 1
		self_damage = math.ceil(row.power * 0.1)
		warnings[#warnings + 1] = "回路嚴重過熱：詠唱變慢、Od 消耗增加並承受灼傷"
	elseif current_heat >= warm_at then
		zone, cast_turns = "warm", cast_turns + 1
		warnings[#warnings + 1] = "回路過熱：詠唱多花一回合"
	end
	return {
		valid = true, name = M.name(recipe), od_cost = od_cost,
		cast_turns = cast_turns, range = effect.range,
		radius = effect.radius, power = row.power, damage_type = effect.damage_type,
		heat = row.heat, heat_zone = zone, self_damage = self_damage,
		effect = { kind = effect.kind, rider = effect.rider, targeting = effect.targeting }, warnings = warnings,
	}
end

function M.describe(profile, recipe, context)
	local result = M.evaluate(profile, recipe, context)
	if not result.valid then return result.warnings[1] end
	return string.format("%s：%s／%s，Od %d，威力 %d，詠唱 %d 回合",
		result.name, result.effect.kind, result.effect.rider, result.od_cost, result.power, result.cast_turns)
end

-- Stable UI-friendly comparison; callers may inspect before/after without
-- reconstructing formula inputs or mutating either recipe.
function M.diff(profile, before_recipe, after_recipe, context)
	local before, after = M.evaluate(profile, before_recipe, context), M.evaluate(profile, after_recipe, context)
	return {
		before = before, after = after,
		od_cost = (after.od_cost or 0) - (before.od_cost or 0),
		power = (after.power or 0) - (before.power or 0),
		cast_turns = (after.cast_turns or 0) - (before.cast_turns or 0),
	}
end

return M
