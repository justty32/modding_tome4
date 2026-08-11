-- Runewright 載入自我檢查。用天賦常數名稱字串查表，避免 nil 讓 ipairs 提早停止而假綠。
local M = {}

local expected = {
	["spell/runecraft"] = {
		"T_RW_ENGRAVE_RUNE", "T_RW_RUNIC_BOLT", "T_RW_RUNE_DISCHARGE",
	},
	["spell/runic-mastery"] = {
		"T_RW_RUNIC_MASTERY", "T_RW_RESONANT_MIND",
	},
	["spell/inscription-lore"] = {
		"T_RW_INSCRIPTION_LORE", "T_RW_RUNEBOARD",
	},
	["spell/futhark-freyr"] = {
		"T_RW_FEHU", "T_RW_THURISAZ", "T_RW_KENAZ", "T_RW_WUNJO",
	},
	["spell/futhark-heimdall"] = {
		"T_RW_HAGALAZ", "T_RW_ISA", "T_RW_ALGIZ", "T_RW_SOWILO",
	},
	["spell/futhark-tyr"] = {
		"T_RW_TIWAZ", "T_RW_EHWAZ", "T_RW_MANNAZ", "T_RW_OTHALA",
	},
}

local function checkTalents(ActorTalents)
	local trees_ok, talents_ok = true, true
	for type_name, constants in pairs(expected) do
		local tree = ActorTalents.talents_types_def[type_name]
		if not tree or #tree.talents ~= #constants then trees_ok = false end
		for _, constant in ipairs(constants) do
			local tid = ActorTalents[constant]
			local talent = tid and ActorTalents.talents_def[tid]
			if not talent or talent.type[1] ~= type_name then talents_ok = false end
		end
	end
	return trees_ok, talents_ok
end

local function checkResonance(res)
	if type(res) ~= "table" or type(res.evaluate) ~= "function" or #res.defs ~= 4 then return false end
	local ids = {}
	for _, def in ipairs(res.defs) do
		if not def.id or ids[def.id] or type(def.effects) ~= "table" or not next(def.effects) then return false end
		ids[def.id] = true
	end
	local active = res.evaluate {
		{ id = "RUNE:_MANASURGE_1", kind = "runes" },
		{ id = "INFUSION:_REGENERATION_2", kind = "infusions" },
	}
	return #active == 1 and active[1].id == "surge"
end

function M.run(ActorTalents, ActorTemporaryEffects, ActorResource, Birther)
	local trees_ok, talents_ok = checkTalents(ActorTalents)
	local res = _G.__runewright_resonance
	local board_loaded, board = pcall(require, "mod.dialogs.RunewrightRuneBoard")
	local data_loaded, board_data = pcall(dofile, "/data-runewright/lib/rune_board_data.lua")
	local board_ok = board_loaded and type(board) == "table" and type(board.new) == "function"
		and data_loaded and type(board_data.gather) == "function"
		and ActorTalents.talents_def[ActorTalents.T_RW_RUNEBOARD] ~= nil
		and type(res) == "table" and type(res.diff) == "function"
		and type(res.withReplacement) == "function"

	local mage = Birther:getBirthDescriptor("class", "Mage")
	local checks = {
		{ "resource", ActorResource.resources_def.runecharge ~= nil },
		{ "pool", ActorTalents.talents_def[ActorTalents.T_RUNE_CHARGE_POOL] ~= nil },
		{ "runeboard", board_ok },
		{ "trees", trees_ok },
		{ "talents", talents_ok },
		{ "effects", ActorTemporaryEffects.tempeffect_def.EFF_RW_INHERITANCE ~= nil },
		{ "resonance", checkResonance(res) },
		{ "subclass", Birther:getBirthDescriptor("subclass", "Runewright") ~= nil },
		{ "allowed", mage and mage.descriptor_choices.subclass.Runewright == "allow" },
	}
	for _, check in ipairs(checks) do
		print(("[RUNEWRIGHT] selfcheck %s = %s"):format(check[1], check[2] and "OK" or "FAIL"))
	end
	print "[RUNEWRIGHT] hook complete"
end

return M
