-- Pure composition formula.  It accepts plain tables only: no actor, game, RNG,
-- or mutation.  Keep all v0.2 UI previews and v0.3 casts on this one evaluator.
local Schema = dofile("/data-magecraft/lib/schema.lua")
local M = {}

M.verses_to_turns = { [1] = 1, [2] = 2, [3] = 3, [4] = 3 }
local scale = {
	[1] = { od_cost = 18, power = 42, heat = 1 },
	[2] = { od_cost = 42, power = 100, heat = 4 },
	[3] = { od_cost = 78, power = 210, heat = 9 },
	[4] = { od_cost = 120, power = 330, heat = 15 },
}

-- Each pair has gameplay meaning independent of damage colour.  The resolver in
-- caster.lua can translate kind/rider/targeting into engine calls later.
local recipes = {
	fire = {
		interference = { kind = "bolt", rider = "burn", targeting = "bolt", range = 6, radius = 0, damage_type = "FIRE" },
		projection = { kind = "reinforcement", rider = "flame_blade", targeting = "self", range = 0, radius = 0, damage_type = "FIRE" },
 familiar = { kind = "familiar", rider = "ember", targeting = "self", range = 0, radius = 0, damage_type = "FIRE" },
		reinforcement = { kind = "reinforcement", rider = "fervor", targeting = "self", range = 0, radius = 0, damage_type = "FIRE" },
	},
	water = {
 transmutation = { kind = "transmutation", rider = "cooling", targeting = "self", range = 0, radius = 0, damage_type = "COLD" },
		interference = { kind = "bolt", rider = "slow", targeting = "bolt", range = 5, radius = 0, damage_type = "COLD" },
		reinforcement = { kind = "ward", rider = "cleanse", targeting = "self", range = 0, radius = 0, damage_type = "COLD" },
		projection = { kind = "burst", rider = "mist", targeting = "ball", range = 5, radius = 1, damage_type = "COLD" },
	},
	earth = {
 projection = { kind = "burst", rider = "pin", targeting = "ball", range = 5, radius = 1, damage_type = "PHYSICAL" },
 transmutation = { kind = "transmutation", rider = "repair", targeting = "self", range = 0, radius = 0, damage_type = "PHYSICAL" },
		interference = { kind = "burst", rider = "knockback", targeting = "ball", range = 3, radius = 1, damage_type = "PHYSICAL" },
		reinforcement = { kind = "ward", rider = "stone_skin", targeting = "self", range = 0, radius = 0, damage_type = "PHYSICAL" },
	},
 air = {
 interference = { kind = "bolt", rider = "disarm", targeting = "bolt", range = 7, radius = 0, damage_type = "LIGHTNING" },
 reinforcement = { kind = "reinforcement", rider = "haste", targeting = "self", range = 0, radius = 0, damage_type = "LIGHTNING" },
 projection = { kind = "burst", rider = "pull", targeting = "ball", range = 5, radius = 2, damage_type = "LIGHTNING" },
 familiar = { kind = "familiar", rider = "gale", targeting = "self", range = 0, radius = 0, damage_type = "LIGHTNING" },
 },
 ether = {
 interference = { kind = "bolt", rider = "disrupt", targeting = "bolt", range = 6, radius = 0, damage_type = "ARCANE" },
 ward = { kind = "ward", rider = "spellguard", targeting = "self", range = 0, radius = 2, damage_type = "ARCANE" },
 },
 imaginary = {
 transmutation = { kind = "transmutation", rider = "blink", targeting = "ball", range = 5, radius = 0, damage_type = "DARKNESS" },
 interference = { kind = "bolt", rider = "weaken", targeting = "bolt", range = 5, radius = 0, damage_type = "DARKNESS" },
 ward = { kind = "ward", rider = "phase", targeting = "self", range = 0, radius = 2, damage_type = "DARKNESS" },
 },
}

function M.why_invalid(recipe)
	if type(recipe) ~= "table" then return "recipe 必須是資料表" end
	if not Schema.validElement(recipe.element) then return "尚未開放的屬性：" .. tostring(recipe.element) end
	if not Schema.validSystem(recipe.system) then return "尚未開放的系統：" .. tostring(recipe.system) end
	if not Schema.validVerses(recipe.verses) then return "節數必須是 1、2、3 或 4" end
	if not Schema.validCombination(recipe.element, recipe.system) then return "此組合尚無明確效果語意" end
	return nil
end

function M.valid(recipe) return M.why_invalid(recipe) == nil end

local labels = { fire = "火", water = "水", earth = "地", interference = "干涉", reinforcement = "強化", projection = "投影", familiar = "使魔", ward = "結界", transmutation = "轉換", air = "風", ether = "以太", imaginary = "虛數" }
function M.name(recipe)
	return (recipe.verses == 1 and "單節" or tostring(recipe.verses) .. "節")
		.. "・" .. labels[recipe.element] .. "・" .. labels[recipe.system]
end

local function finite(value, fallback)
	value = tonumber(value)
	if not value or value ~= value or value == math.huge or value == -math.huge then return fallback end
	return value
end

function M.heatThresholds(profile)
	profile = type(profile) == "table" and profile or {}
	local circuits = type(profile.circuits) == "table" and profile.circuits or {}
	local quality = math.max(1, math.min(5, math.floor(finite(circuits.quality, 1))))
	return 10 + quality * 2, 20 + quality * 3
end

local descriptions = {
 blink = "穿越虛數空間移動至視線內空地",
 flame_blade = "投影火焰武裝，近戰命中附加火焰傷害",
 ember = "召喚限時戰鬥使魔協同攻擊；只支付術式 Od",
 gale = "召喚限時偵察使魔，感知生物與陷阱並偵隱；只支付術式 Od",
 pin = "投影地刺造成範圍傷害並定身",
 cooling = "將積熱轉換回 Od；冷卻時無法憑空獲利",
 repair = "以 Od 修復自身生命",
 disarm = "風刃傷害並繳械敵人",
 haste = "加速移動與行動",
 pull = "範圍雷傷並將敵人拉向中心",
 disrupt = "以太衝擊並干擾施法",
 spellguard = "在腳下建立抵抗術式的結界，離開範圍失效",
 weaken = "虛數侵蝕降低敵人傷害",
 phase = "在腳下建立虛化結界，提高閃避但降低輸出",

	burn = "火焰彈命中後持續灼燒",
	fervor = "暫時提高自身物理與法術強度",
	slow = "冰寒彈命中後降低目標速度",
	cleanse = "淨化自身負面狀態並提高所有抗性",
	mist = "範圍冰寒傷害並以霧氣降低命中",
	knockback = "範圍物理傷害並擊退敵人",
	stone_skin = "以石膚暫時提高自身所有抗性",
}

function M.evaluate(profile, recipe, context)
	local reason = M.why_invalid(recipe)
	if reason then return { valid = false, warnings = { reason } } end
	local row, effect = scale[recipe.verses], recipes[recipe.element][recipe.system]
	context = type(context) == "table" and context or {}
	profile = type(profile) == "table" and profile or {}
 local control = math.max(0, math.min(100, finite(profile.control, 0)))
 local cost_multiplier = 1 - control * 0.002
 local heat, power, penetration, duration_bonus = row.heat, row.power, 0, 0
 if profile.affinity == recipe.element then cost_multiplier = cost_multiplier * 0.85; heat = heat + 1 end
 if profile.origin == "preservation" then heat = math.max(0, heat - 1); power = power * 0.85
 elseif profile.origin == "flow" then cost_multiplier = cost_multiplier * 0.8; heat = heat + 2
 elseif profile.origin == "destruction" then penetration = 20; duration_bonus = -1 end
 local equipment = type(profile.equipment) == "table" and profile.equipment or {}
 cost_multiplier = cost_multiplier * (1 - math.max(0, math.min(50, finite(equipment.od_discount, 0))) / 100)
 power = power * (1 + math.max(-50, math.min(100, finite(equipment.power_bonus, 0))) / 100)
 heat = math.max(0, heat - math.max(0, math.min(10, finite(equipment.heat_reduction, 0))))
 local current_heat = math.max(0, math.floor(finite(context.heat, 0)))
	local warm_at, severe_at = M.heatThresholds(profile)
	local zone, od_cost, cast_turns, self_damage_fraction, warnings = "cold", math.ceil(row.od_cost * cost_multiplier), M.verses_to_turns[recipe.verses], 0, {}
	if current_heat >= severe_at then
		zone, od_cost, cast_turns = "severe", math.ceil(od_cost * 1.5), math.min(3, cast_turns + 1)
		self_damage_fraction = 0.01
		warnings[#warnings + 1] = "回路嚴重過熱：詠唱最多三回合、Od 消耗增加；每回合灼傷最大生命的 1%（至少 1）"
	elseif current_heat >= warm_at then
		zone, cast_turns = "warm", math.min(3, cast_turns + 1)
		warnings[#warnings + 1] = "回路過熱：詠唱增加一回合，最多三回合"
	end
	return {
		valid = true, name = M.name(recipe), od_cost = od_cost,
		cast_turns = cast_turns, range = effect.range,
		radius = effect.radius, power = math.floor(power), penetration = penetration, duration_bonus = duration_bonus, damage_type = effect.damage_type,
		heat = heat, heat_zone = zone, self_damage_fraction = self_damage_fraction,
		heat_thresholds = { warm = warm_at, severe = severe_at },
		effect = { kind = effect.kind, rider = effect.rider, targeting = effect.targeting, description = descriptions[effect.rider] }, warnings = warnings,
	}
end

function M.describe(profile, recipe, context)
	local result = M.evaluate(profile, recipe, context)
	if not result.valid then return result.warnings[1] end
	return string.format("%s：%s，Od %d，威力 %d，詠唱 %d 回合",
		result.name, result.effect.description, result.od_cost, result.power, result.cast_turns)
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
