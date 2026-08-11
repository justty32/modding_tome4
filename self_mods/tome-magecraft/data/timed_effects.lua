newEffect {
	name = "MAGECRAFT_CHANTING", desc = "魔術詠唱",
	long_desc = function(self)
		local p = self.magecraft and self.magecraft.pending
		return p and ("正在組成術式，尚餘 %d 回合。移動或受傷會中斷且不退還 Od。"):format(p.remaining)
			or "術式正等待發動。"
	end,
	type = "magical", subtype = { arcane = true }, status = "beneficial",
	parameters = {},
	on_gain = function() return "#Target# 開始詠唱。", "+詠唱" end,
	on_lose = function() return "#Target# 的詠唱結束。", "-詠唱" end,
}

newEffect {
	name = "MAGECRAFT_SCORCHED", desc = "術式灼燒",
	long_desc = function(self, eff) return ("每回合受到 %d 點火焰傷害。"):format(eff.power) end,
	type = "magical", subtype = { fire = true }, status = "detrimental",
	parameters = { power = 5 },
	on_timeout = function(self, eff)
		if self.dead then return true end
		self:takeHit(eff.power, eff.src or self)
	end,
}

newEffect {
	name = "MAGECRAFT_SLOWED", desc = "水縛",
	long_desc = function(self, eff) return ("整體速度降低 %d%%。"):format(eff.slow * 100) end,
	type = "magical", subtype = { cold = true, slow = true }, status = "detrimental",
	parameters = { slow = 0.15 },
	activate = function(self, eff) eff.tmp = self:addTemporaryValue("global_speed_add", -eff.slow) end,
	deactivate = function(self, eff) self:removeTemporaryValue("global_speed_add", eff.tmp) end,
}

newEffect {
	name = "MAGECRAFT_MISTED", desc = "霧障",
	long_desc = function(self, eff) return ("命中降低 %d。"):format(eff.power) end,
	type = "magical", subtype = { water = true }, status = "detrimental",
	parameters = { power = 8 },
	activate = function(self, eff) eff.tmp = self:addTemporaryValue("combat_atk", -eff.power) end,
	deactivate = function(self, eff) self:removeTemporaryValue("combat_atk", eff.tmp) end,
}

newEffect {
	name = "MAGECRAFT_WARD", desc = "組成結界",
	long_desc = function(self, eff) return ("所有抗性提高 %d%%。"):format(eff.power) end,
	type = "magical", subtype = { ward = true }, status = "beneficial",
	parameters = { power = 10 },
	activate = function(self, eff) eff.tmp = self:addTemporaryValue("resists", { all = eff.power }) end,
	deactivate = function(self, eff) self:removeTemporaryValue("resists", eff.tmp) end,
}

newEffect {
	name = "MAGECRAFT_REINFORCED", desc = "強化術式",
	long_desc = function(self, eff) return ("物理與法術強度提高 %d。"):format(eff.power) end,
	type = "magical", subtype = { arcane = true }, status = "beneficial",
	parameters = { power = 10 },
	activate = function(self, eff)
		eff.phy = self:addTemporaryValue("combat_physpower", eff.power)
		eff.spl = self:addTemporaryValue("combat_spellpower", eff.power)
	end,
	deactivate = function(self, eff)
		self:removeTemporaryValue("combat_physpower", eff.phy)
		self:removeTemporaryValue("combat_spellpower", eff.spl)
	end,
}
