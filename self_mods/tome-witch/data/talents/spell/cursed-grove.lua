-- 詛咒森林：荊棘、衰敗與林蔭護符，提供女巫第二套攻防節奏。
local DamageType = require "engine.DamageType"

newTalentType {
	type = "spell/cursed-grove", name = "詛咒森林",
	description = "喚醒女巫森林的荊棘、陰影與古老怨念。",
	generic = false, allow_random = true,
}

newTalent {
	name = "荊棘咒", short_name = "WITCH_BRIAR_HEX",
	image = "talents/thorn_grab.png", type = { "spell/cursed-grove", 1 },
	mode = "activated", points = 5, mana = 12, cooldown = 5, range = 6,
	is_spell = true, requires_target = true,
	tactical = { ATTACK = { NATURE = 2 }, DISABLE = { pin = 1 } },
	target = function(self, t) return { type = "hit", range = self:getTalentRange(t), talent = t } end,
	getDamage = function(self, t) return 18 + self:combatTalentSpellDamage(t, 15, 150) end,
	getDuration = function(self, t) return 2 + math.floor(self:getTalentLevel(t) / 3) end,
	action = function(self, t)
		local tg = self:getTalentTarget(t)
		local x, y = self:getTarget(tg)
		if not x or not y then return nil end
		self:project(tg, x, y, DamageType.NATURE, self:spellCrit(t.getDamage(self, t)))
		local target = game.level.map(x, y, Map.ACTOR)
		if target and not target.dead and target:canBe("pin") then
			target:setEffect(target.EFF_PINNED, t.getDuration(self, t), { apply_power = self:combatSpellpower() })
		end
		game.level.map:particleEmitter(x, y, 1, "stone_spikes", {})
		return true
	end,
	info = function(self, t)
		return ("令荊棘刺穿目標，造成 %0.1f 點自然傷害，並嘗試定身 %d 回合。"):format(
			self:damDesc("NATURE", t.getDamage(self, t)), t.getDuration(self, t))
	end,
}

newTalent {
	name = "衰敗咒", short_name = "WITCH_WITHERING_HEX",
	image = "talents/curse_of_defenselessness.png", type = { "spell/cursed-grove", 2 },
	mode = "activated", points = 5, mana = 16, cooldown = 8, range = 7,
	is_spell = true, requires_target = true,
	tactical = { ATTACK = { NATURE = 1 }, DISABLE = { slow = 2 } },
	target = function(self, t) return { type = "hit", range = self:getTalentRange(t), talent = t } end,
	getDamage = function(self, t) return 14 + self:combatTalentSpellDamage(t, 12, 120) end,
	getSlow = function(self, t) return self:combatTalentScale(t, 0.15, 0.35) end,
	getDuration = function(self, t) return 3 + math.floor(self:getTalentLevel(t) / 3) end,
	action = function(self, t)
		local tg = self:getTalentTarget(t)
		local x, y = self:getTarget(tg)
		if not x or not y then return nil end
		self:project(tg, x, y, DamageType.NATURE, self:spellCrit(t.getDamage(self, t)))
		local target = game.level.map(x, y, Map.ACTOR)
		if target and not target.dead and target:canBe("slow") then
			target:setEffect(target.EFF_SLOW, t.getDuration(self, t), {
				power = t.getSlow(self, t), apply_power = self:combatSpellpower(),
			})
		end
		game:playSoundNear(self, "talents/spell_generic")
		return true
	end,
	info = function(self, t)
		return ("以衰敗侵蝕目標，造成 %0.1f 點自然傷害，並使其整體速度降低 %d%%，持續 %d 回合。"):format(
			self:damDesc("NATURE", t.getDamage(self, t)), t.getSlow(self, t) * 100, t.getDuration(self, t))
	end,
}

newTalent {
	name = "林蔭護符", short_name = "WITCH_GROVE_WARD",
	image = "talents/arcane_shield.png", type = { "spell/cursed-grove", 3 },
	mode = "activated", points = 5, mana = 22, cooldown = 12, is_spell = true,
	tactical = { DEFEND = 2 },
	on_pre_use = function(self, t) return not self:hasEffect(self.EFF_DAMAGE_SHIELD) end,
	getShield = function(self, t) return 35 + self:combatTalentSpellDamage(t, 25, 180) end,
	getDuration = function(self, t) return 4 end,
	action = function(self, t)
		self:setEffect(self.EFF_DAMAGE_SHIELD, t.getDuration(self, t), {
			power = self:spellCrit(t.getShield(self, t)), color = { 0.25, 0.65, 0.25 },
		})
		game:playSoundNear(self, "talents/heal")
		return true
	end,
	info = function(self, t)
		return ("以林蔭護符包覆自身，產生可吸收 %d 點傷害、持續 %d 回合的護盾。"):format(
			t.getShield(self, t), t.getDuration(self, t))
	end,
}

newTalent {
	name = "森林怨念", short_name = "WITCH_FOREST_GRUDGE",
	image = "talents/darkness.png", type = { "spell/cursed-grove", 4 },
	mode = "activated", points = 5, mana = 30, cooldown = 18, range = 7, radius = 3,
	is_spell = true, requires_target = true,
	tactical = { ATTACKAREA = { NATURE = 2, DARKNESS = 2 }, DISABLE = { blind = 1 } },
	target = function(self, t)
		return { type = "ball", range = self:getTalentRange(t), radius = self:getTalentRadius(t),
			selffire = false, talent = t }
	end,
	getDamage = function(self, t) return 30 + self:combatTalentSpellDamage(t, 25, 220) end,
	getDuration = function(self, t) return 2 + math.floor(self:getTalentLevel(t) / 3) end,
	action = function(self, t)
		local tg = self:getTalentTarget(t)
		local x, y = self:getTarget(tg)
		if not x or not y then return nil end
		local half = self:spellCrit(t.getDamage(self, t) / 2)
		self:project(tg, x, y, DamageType.NATURE, half)
		self:project(tg, x, y, DamageType.DARKNESS, half)
		local dur, apply = t.getDuration(self, t), self:combatSpellpower()
		self:project(tg, x, y, function(px, py)
			local target = game.level.map(px, py, Map.ACTOR)
			if target and not target.dead and target:canBe("blind") then
				target:setEffect(target.EFF_BLINDED, dur, { apply_power = apply })
			end
		end)
		game.level.map:particleEmitter(x, y, tg.radius, "ball_darkness", { radius = tg.radius })
		return true
	end,
	info = function(self, t)
		return ("釋放森林的怨念，對半徑 %d 內造成合計 %0.1f 點自然與暗影傷害，並致盲 %d 回合。"):format(
			self:getTalentRadius(t), t.getDamage(self, t), t.getDuration(self, t))
	end,
}
