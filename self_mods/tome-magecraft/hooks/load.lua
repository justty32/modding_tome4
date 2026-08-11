local class = require "engine.class"
local ActorTalents = require "engine.interface.ActorTalents"
local ActorTemporaryEffects = require "engine.interface.ActorTemporaryEffects"
local ActorResource = require "engine.interface.ActorResource"

local function grant(actor)
	local lib = _G.__magecraft
	if not (actor and lib) then return end
	local state = lib.state.open(actor)
	for slot = 1, state.slot_capacity do
		local tid = ActorTalents["T_MAGECRAFT_SIGIL_" .. slot]
		if tid and not actor:knowTalent(tid) then actor:learnTalent(tid, true, nil, { no_unlearn = true }) end
	end
	local defaults = {
		{ element = "fire", system = "interference", verses = 1 },
		{ element = "water", system = "reinforcement", verses = 2 },
		{ element = "earth", system = "interference", verses = 3 },
	}
	for slot = 1, state.slot_capacity do
		if not state.sigils[slot] then lib.state.setSigil(actor, slot, defaults[slot]) end
	end
end

class:bindHook("ToME:load", function()
	_G.__magecraft = {
		schema = dofile("/data-magecraft/lib/schema.lua"),
		formula = dofile("/data-magecraft/lib/formula.lua"),
		state = dofile("/data-magecraft/lib/state.lua"),
	}
	_G.__magecraft.caster = dofile("/data-magecraft/lib/caster.lua")

	ActorTalents:loadDefinition("/data-magecraft/talents/pool.lua")
	dofile("/data-magecraft/resources.lua")
	ActorTemporaryEffects:loadDefinition("/data-magecraft/timed_effects.lua")
	ActorTalents:loadDefinition("/data-magecraft/talents/magecraft.lua")

	local lib = _G.__magecraft
	local base = lib.formula.evaluate({ circuits = { quality = 3 } },
		{ element = "fire", system = "interference", verses = 1 }, { heat = 0 })
	local hot = lib.formula.evaluate({ circuits = { quality = 1 } },
		{ element = "fire", system = "interference", verses = 1 }, { heat = 99 })
	local mock = {}
	lib.state.open(mock, { rng = function(low) return low end, affinity = "fire" })
	local born_od, born_q = mock.od, mock.magecraft.circuits.quantity
	mock.od = 7
	lib.state.open(mock, { rng = function(low, high) return high end })
	local state_ok = mock.od == 7 and mock.magecraft.circuits.quantity == born_q and born_od == born_q * 3
	local slots_ok = true
	for slot = 1, 8 do
		local tid = ActorTalents["T_MAGECRAFT_SIGIL_" .. slot]
		if not (tid and ActorTalents.talents_def[tid]) then slots_ok = false end
	end
	local dialog_ok = pcall(require, "mod.dialogs.MagecraftCircuitDialog")
	local checks = {
		{ "resource", ActorResource.resources_def.od ~= nil },
		{ "pool", ActorTalents.T_MAGECRAFT_OD_POOL ~= nil },
		{ "effects", ActorTemporaryEffects.tempeffect_def.EFF_MAGECRAFT_CHANTING ~= nil },
		{ "slots", slots_ok },
		{ "formula", base.valid and base.od_cost == 18 and base.power == 42 and base.heat_zone == "cold"
			and hot.heat_zone == "severe" and hot.self_damage > 0 },
		{ "state", state_ok },
		{ "dialogs", dialog_ok },
	}
	for _, check in ipairs(checks) do
		print(("[MAGECRAFT] selfcheck %s = %s"):format(check[1], check[2] and "OK" or "FAIL"))
	end
	print("[MAGECRAFT] hook complete")
end)

class:bindHook("ToME:birthDone", function()
	grant(game and game.player)
end)

class:bindHook("Game:alterGameMenu", function(self, data)
	local actor = game and game.player
	if not actor then return end
	table.insert(data.menu, 1, { "魔術回路", function()
		data.unregister()
		grant(actor)
		game:registerDialog(require("mod.dialogs.MagecraftCircuitDialog").new(actor))
	end })
end)
