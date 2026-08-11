newTalentType {
	name = "magecraft sigils",
	type = "magecraft/sigils",
	description = "刻印槽保存組成式術式；改寫配方不花天賦點。",
}

for slot = 1, 8 do
	newTalent {
		name = "術式槽 " .. slot,
		short_name = "MAGECRAFT_SIGIL_" .. slot,
		type = { "magecraft/sigils", 1 },
		points = 1,
		mode = "activated",
		is_spell = true,
		no_unlearn_last = true,
		no_auto_hotkey = slot > 3,
		on_pre_use = function(self, t, silent)
			local state = _G.__magecraft and _G.__magecraft.state.ensure(self)
			if state and state.sigils[slot] then return true end
			if not silent and game then game.logPlayer(self, "術式槽 %d 尚未刻印。", slot) end
			return false
		end,
		action = function(self, t)
			return _G.__magecraft.caster.begin(self, slot, t)
		end,
		info = function(self)
			local lib = _G.__magecraft
			if not lib then return "魔術資料尚未載入。" end
			local state = lib.state.ensure(self)
			local recipe = state.sigils[slot]
			if not recipe then return "空的刻印槽。從 Escape 選單開啟「魔術回路」寫入術式。" end
			return lib.formula.describe({ circuits = state.circuits, affinity = state.affinity, control = state.control },
				recipe, { heat = state.heat })
		end,
	}
end
