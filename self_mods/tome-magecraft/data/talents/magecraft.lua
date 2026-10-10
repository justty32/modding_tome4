newTalentType {
	name = "magecraft sigils",
	type = "magecraft/sigils",
	description = "刻印槽保存組成式術式；改寫配方不花天賦點；研究解鎖更多組合。確認重刻消耗一回合，十格內須無敵人且未詠唱。",
}

local function resultFor(actor, slot)
	local lib = _G.__magecraft
	local state = actor.magecraft or {}
	return lib.formula.evaluate(lib.state.profile(actor), (state.sigils or {})[slot], { heat = state.heat }), state
end

local slot_icons = {"flame", "freeze", "stone_skin", "lightning", "arcane_power", "phase_door", "summon", "disruption_shield"}
for slot = 1, 8 do
	newTalent {
		name = "術式槽 " .. slot,
		image = "talents/" .. slot_icons[slot] .. ".png",
		short_name = "MAGECRAFT_SIGIL_" .. slot,
		type = { "magecraft/sigils", 1 },
		points = 1,
		mode = "activated",
		is_spell = true,
		no_unlearn_last = true,
		no_auto_hotkey = slot > 3,
		range = function(self) local result = resultFor(self, slot) return result.range or 0 end,
		target = function(self)
			local result = resultFor(self, slot)
			if result.valid and result.effect.targeting == "self" then return {type="hit", range=0, nowarning=true} end
			return { type = result.valid and result.effect.targeting == "ball" and "ball" or "bolt",
				range = result.range or 0, radius = result.radius or 0, selffire = false }
		end,
		on_pre_use = function(self, t, silent)
			local result, state = resultFor(self, slot)
			if state.opened and slot <= state.slot_capacity and not state.pending
				and result.valid and self:getOd() >= result.od_cost
				and (not _G.__magecraft.progression or _G.__magecraft.progression.available(self, state.sigils[slot])) then return true end
			if not silent and game then game.logPlayer(self, "無法施術：請確認刻印、Od 與目前詠唱狀態。") end
			return false
		end,
		action = function(self, t)
			return _G.__magecraft.caster.begin(self, slot, t)
		end,
		info = function(self)
			local lib = _G.__magecraft
			if not lib then return "魔術資料尚未載入。" end
			local state = self.magecraft or {}
			local recipe = (state.sigils or {})[slot]
			if not recipe then return "空的刻印槽。從 Escape 選單開啟「魔術回路」寫入術式。" end
			return lib.formula.describe(lib.state.profile(self),
				recipe, { heat = state.heat })
		end,
	}
end
