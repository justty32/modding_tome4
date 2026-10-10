-- Load-time checks run after all Magecraft definitions and stores are registered.
-- Dependencies come from hooks/load.lua to preserve the original require timing.
return function(ActorTalents, ActorTemporaryEffects, ActorResource)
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
	local sigil_dialog_ok = pcall(require, "mod.dialogs.MagecraftSigilDialog")
	local research_dialog_ok = pcall(require, "mod.dialogs.MagecraftResearchDialog")
	local contract_dialog_ok = pcall(require, "mod.dialogs.MagecraftContractDialog")
	local checks = {
		{ "resource", ActorResource.resources_def.od ~= nil },
		{ "pool", ActorTalents.T_MAGECRAFT_OD_POOL ~= nil },
		{ "effects", ActorTemporaryEffects.tempeffect_def.EFF_MAGECRAFT_CHANTING ~= nil },
		{ "slots", slots_ok },
		{ "formula", base.valid and base.od_cost == 18 and base.power == 42 and base.heat_zone == "cold"
			and hot.heat_zone == "severe" and hot.self_damage_fraction > 0 },
		{ "state", state_ok },
		{ "dialogs", dialog_ok and sigil_dialog_ok and research_dialog_ok and contract_dialog_ok },
		{ "research", #lib.progression.research >= 16 },
		{ "servants", #lib.summoning.catalog == 7 and ActorTalents.T_MAGECRAFT_NOBLE ~= nil },
		{ "visuals", type(lib.visuals.emit) == "function" and type(lib.visuals.attach) == "function"
			and loadfile("/data/gfx/particles/magecraft_seal.lua") ~= nil
			and loadfile("/data/gfx/particles/magecraft_trace.lua") ~= nil
			and loadfile("/data/gfx/particles/magecraft_sparks.lua") ~= nil },
		{ "world", loadfile("/data-magecraft/zones/academy/zone.lua") ~= nil
			and loadfile("/data-magecraft/zones/leyline/zone.lua") ~= nil },
	}
	for _, check in ipairs(checks) do
		print(("[MAGECRAFT] selfcheck %s = %s"):format(check[1], check[2] and "OK" or "FAIL"))
	end
end
