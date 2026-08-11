local DamageType = require "engine.DamageType"
local Map = require "engine.Map"

newTalentType {
    type = "spell/cauldron",
    name = "釜藥",
    description = "以釜藥調製戰場：沸湯、催化、苦湯與賢者釜火。",
    generic = false,
    allow_random = true,
}

local function sageBonus(self)
    if self:knowTalent(self.T_CP_SAGE_CAULDRON_FIRE) then
        local t = self:getTalentFromId(self.T_CP_SAGE_CAULDRON_FIRE)
        return 1 + t.getPower(self, t)
    end
    return 1
end

local function pinDollBonus(self, target, damtype)
    local eff = target and target:hasEffect(target.EFF_CP_PIN_DOLL)
    if eff and eff.src == self and (damtype == DamageType.NATURE or damtype == DamageType.DARKNESS or damtype == DamageType.POISON) then
        return 1 + eff.power / 100
    end
    return 1
end

local function poisonDiseaseCount(target)
    local nb = 0
    for eff_id, p in pairs(target.tmp or {}) do
        local e = target.tempeffect_def[eff_id]
        if e and e.status == "detrimental" and (e.subtype.poison or e.subtype.disease) then nb = nb + 1 end
    end
    return nb
end

newTalent {
    name = "沸釜",
    short_name = "CP_BOILING_CAULDRON",
    image = "talents/acidic_spray.png",
    type = { "spell/cauldron", 1 },
    mode = "activated",
    points = 5,
    mana = 20,
    cooldown = 10,
    range = 6,
    radius = 2,
    requires_target = true,
    is_spell = true,
    tactical = { ATTACKAREA = { NATURE = 2 }, HEAL = 1 },
    getDamage = function(self, t) return self:combatTalentSpellDamage(t, 25, 150) * sageBonus(self) end,
    getHeal = function(self, t) return self:combatTalentSpellDamage(t, 15, 75) * sageBonus(self) end,
    target = function(self, t)
        return { type = "ball", range = self:getTalentRange(t), radius = self:getTalentRadius(t), friendlyfire = false, talent = t }
    end,
    action = function(self, t)
        local tg = self:getTalentTarget(t)
        local x, y = self:getTarget(tg)
        if not x or not y then return nil end
        self:project(tg, x, y, function(px, py)
            local a = game.level.map(px, py, Map.ACTOR)
            if not a then return end
            if self:reactionToward(a) < 0 then
                DamageType:get(DamageType.NATURE).projector(self, px, py, DamageType.NATURE, self:spellCrit(t.getDamage(self, t) * pinDollBonus(self, a, DamageType.NATURE)))
            elseif self:reactionToward(a) >= 0 then
                a:heal(t.getHeal(self, t), self)
            end
        end)
        game.level.map:particleEmitter(x, y, self:getTalentRadius(t), "slime")
        return true
    end,
    info = function(self, t)
        return ("在半徑 %d 內潑灑沸釜。敵人受到 %0.1f 自然傷害，友方回復 %d 生命。"):
            format(self:getTalentRadius(t), self:damDesc(DamageType.NATURE, t.getDamage(self, t)), t.getHeal(self, t))
    end,
}

newTalent {
    name = "催化",
    short_name = "CP_CATALYZE",
    image = "talents/toxic_death.png",
    type = { "spell/cauldron", 2 },
    mode = "activated",
    points = 5,
    mana = 16,
    cooldown = 8,
    range = 7,
    requires_target = true,
    is_spell = true,
    tactical = { ATTACK = { NATURE = 2 } },
    getDamage = function(self, t) return self:combatTalentSpellDamage(t, 35, 180) * sageBonus(self) end,
    getPer = function(self, t) return self:combatTalentScale(t, 0.25, 0.55, 0.75) end,
    target = function(self, t) return { type = "bolt", range = self:getTalentRange(t), talent = t } end,
    action = function(self, t)
        local tg = self:getTalentTarget(t)
        local x, y, target = self:getTarget(tg)
        if not target or not self:canProject(tg, x, y) then return nil end
        local dam = t.getDamage(self, t) * (1 + poisonDiseaseCount(target) * t.getPer(self, t)) * pinDollBonus(self, target, DamageType.NATURE)
        self:project(tg, x, y, DamageType.NATURE, self:spellCrit(dam))
        return true
    end,
    info = function(self, t)
        return ("催化目標身上的毒與疾病，造成 %0.1f 自然傷害；每個毒/疾病效果使傷害提高 %d%%。"):
            format(self:damDesc(DamageType.NATURE, t.getDamage(self, t)), t.getPer(self, t) * 100)
    end,
}

newTalent {
    name = "苦湯",
    short_name = "CP_BITTER_BREW",
    image = "talents/acidic_skin.png",
    type = { "spell/cauldron", 3 },
    mode = "activated",
    points = 5,
    mana = 24,
    cooldown = 12,
    radius = 5,
    requires_target = true,
    is_spell = true,
    tactical = { ATTACKAREA = { NATURE = 2 }, DISABLE = 1 },
    getDamage = function(self, t) return self:combatTalentSpellDamage(t, 30, 145) * sageBonus(self) end,
    getPower = function(self, t) return math.floor(self:combatTalentScale(t, 15, 35, 0.75)) end,
    target = function(self, t) return { type = "cone", range = 0, radius = self:getTalentRadius(t), selffire = false, talent = t } end,
    action = function(self, t)
        local tg = self:getTalentTarget(t)
        local x, y = self:getTarget(tg)
        if not x or not y then return nil end
        self:project(tg, x, y, function(px, py)
            local a = game.level.map(px, py, Map.ACTOR)
            if a and self:reactionToward(a) < 0 then
                DamageType:get(DamageType.NATURE).projector(self, px, py, DamageType.NATURE, self:spellCrit(t.getDamage(self, t) * pinDollBonus(self, a, DamageType.NATURE)))
                if rng.percent(t.getPower(self, t)) and a:canBe("blind") then
                    a:setEffect(a.EFF_BLINDED, 3, { apply_power = self:combatSpellpower() })
                elseif rng.percent(t.getPower(self, t)) and a:canBe("confusion") then
                    a:setEffect(a.EFF_CONFUSED, 3, { power = 25, apply_power = self:combatSpellpower() })
                end
            end
        end)
        game:playSoundNear(self, "talents/slime")
        return true
    end,
    info = function(self, t)
        return ("向錐形範圍噴灑苦湯，造成 %0.1f 自然傷害，並有 %d%% 機率致盲或混亂敵人。"):
            format(self:damDesc(DamageType.NATURE, t.getDamage(self, t)), t.getPower(self, t))
    end,
}

newTalent {
    name = "賢者釜火",
    short_name = "CP_SAGE_CAULDRON_FIRE",
    image = "talents/elemental_harmony.png",
    type = { "spell/cauldron", 4 },
    mode = "passive",
    points = 5,
    getPower = function(self, t) return self:combatTalentScale(t, 0.08, 0.28, 0.75) end,
    info = function(self, t)
        return ("你的草藥與釜藥技藝更加純熟，相關治療與傷害提高 %d%%。女巫魔藥、生命藥露與釜藥技能都受此加成。"):
            format(t.getPower(self, t) * 100)
    end,
}
