-- 魔藥調製：女巫的攻擊、控場與解毒工具。效果沿用 ToME 1.7.6 既有傷害與狀態 API。
local DamageType = require "engine.DamageType"

newTalentType {
	type = "spell/witch-brews", name = "魔藥調製",
	description = "把毒藥、藥露與月下蒸氣調進同一只坩堝。",
	generic = false, allow_random = true,
}

newTalent {
	name = "腐蝕魔藥", short_name = "WITCH_CAUSTIC_FLASK",
	image = "talents/acid_splash.png", type = { "spell/witch-brews", 1 },
	mode = "activated", points = 5, mana = 14, cooldown = 5, range = 7, radius = 1,
	is_spell = true, requires_target = true,
	tactical = { ATTACKAREA = { ACID = 2 } },
	target = function(self, t)
		return { type = "ball", range = self:getTalentRange(t), radius = self:getTalentRadius(t),
			selffire = false, talent = t }
	end,
	getDamage = function(self, t) return 18 + self:combatTalentSpellDamage(t, 15, 150) end,
	action = function(self, t)
		local tg = self:getTalentTarget(t)
		local x, y = self:getTarget(tg)
		if not x or not y then return nil end
		self:project(tg, x, y, DamageType.ACID, self:spellCrit(t.getDamage(self, t)))
		game.level.map:particleEmitter(x, y, tg.radius, "ball_acid", { radius = tg.radius })
		game:playSoundNear(self, "talents/slime")
		return true
	end,
	info = function(self, t)
		return ("擲出一瓶腐蝕魔藥，對半徑 %d 內的敵人造成 %0.1f 點酸性傷害。"):format(
			self:getTalentRadius(t), self:damDesc("ACID", t.getDamage(self, t)))
	end,
}

newTalent {
	name = "迷魂蒸氣", short_name = "WITCH_BEGUILING_FUMES",
	image = "talents/poison_gas_trap.png", type = { "spell/witch-brews", 2 },
	mode = "activated", points = 5, mana = 18, cooldown = 9, range = 6, radius = 2,
	is_spell = true, requires_target = true,
	tactical = { ATTACKAREA = { NATURE = 1 }, DISABLE = { confusion = 2 } },
	target = function(self, t)
		return { type = "ball", range = self:getTalentRange(t), radius = self:getTalentRadius(t),
			selffire = false, talent = t }
	end,
	getDamage = function(self, t) return 12 + self:combatTalentSpellDamage(t, 10, 100) end,
	getDuration = function(self, t) return 2 + math.floor(self:getTalentLevel(t) / 2) end,
	getConfusion = function(self, t) return math.floor(self:combatTalentScale(t, 20, 40)) end,
	action = function(self, t)
		local tg = self:getTalentTarget(t)
		local x, y = self:getTarget(tg)
		if not x or not y then return nil end
		self:project(tg, x, y, DamageType.NATURE, self:spellCrit(t.getDamage(self, t)))
		local dur, power, apply = t.getDuration(self, t), t.getConfusion(self, t), self:combatSpellpower()
		self:project(tg, x, y, function(px, py)
			local target = game.level.map(px, py, Map.ACTOR)
			if target and not target.dead and target:canBe("confusion") then
				target:setEffect(target.EFF_CONFUSED, dur, { power = power, apply_power = apply })
			end
		end)
		game.level.map:particleEmitter(x, y, tg.radius, "ball_acid", { radius = tg.radius })
		return true
	end,
	info = function(self, t)
		return ("散出迷魂蒸氣，造成 %0.1f 點自然傷害，並使敵人混亂 %d 回合（強度 %d%%）。"):format(
			self:damDesc("NATURE", t.getDamage(self, t)), t.getDuration(self, t), t.getConfusion(self, t))
	end,
}

local function curableCount(target)
	local count = 0
	for id in pairs(target.tmp or {}) do
		local effect = target.tempeffect_def[id]
		if effect and effect.status == "detrimental" and effect.subtype
			and (effect.subtype.poison or effect.subtype.disease) then count = count + 1 end
	end
	return count
end

newTalent {
	name = "解毒藥露", short_name = "WITCH_ANTIDOTE_DEW",
	image = "talents/infusion__healing.png", type = { "spell/witch-brews", 3 },
	mode = "activated", points = 5, mana = 18, cooldown = 12, is_spell = true,
	tactical = { HEAL = 1, CURE = function(self, t, target)
		return math.min(t.getCures(self, t), curableCount(target or self))
	end },
	getHeal = function(self, t) return 25 + self:combatTalentSpellDamage(t, 20, 120) end,
	getCures = function(self, t) return 1 + math.floor(self:getTalentLevelRaw(t) / 3) end,
	action = function(self, t)
		local removed = self:removeEffectsFilter(self, function(effect)
			return effect.status == "detrimental" and effect.subtype
				and (effect.subtype.poison or effect.subtype.disease)
		end, t.getCures(self, t))
		self:heal(t.getHeal(self, t), self)
		game:playSoundNear(self, "talents/heal")
		game.logSeen(self, "%s 飲下解毒藥露，淨化了 %d 個毒素或疾病。", self:getName():capitalize(), removed)
		return true
	end,
	info = function(self, t)
		return ("飲下藥露，回復 %d 點生命，並移除至多 %d 個毒素或疾病。"):format(
			t.getHeal(self, t), t.getCures(self, t))
	end,
}

newTalent {
	name = "精煉大師", short_name = "WITCH_MASTER_DISTILLER",
	image = "talents/vile_poisons.png", type = { "spell/witch-brews", 4 },
	mode = "passive", points = 5,
	getDamage = function(self, t) return math.floor(self:combatTalentScale(t, 4, 15)) end,
	getCrit = function(self, t) return math.floor(self:combatTalentScale(t, 2, 7)) end,
	passives = function(self, t, p)
		local damage = t.getDamage(self, t)
		self:talentTemporaryValue(p, "inc_damage", {
			[DamageType.NATURE] = damage, [DamageType.ACID] = damage,
		})
		self:talentTemporaryValue(p, "combat_spellcrit", t.getCrit(self, t))
	end,
	info = function(self, t)
		return ("精煉手法使自然與酸性傷害提升 %d%%，法術爆擊率提升 %d%%。"):format(
			t.getDamage(self, t), t.getCrit(self, t))
	end,
}
