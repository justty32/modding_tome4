local DamageType = require "engine.DamageType"
local Map = require "engine.Map"

newTalentType {
    type = "spell/hexcraft",
    name = "咒術",
    description = "以惡眼、針偶與契印削弱敵人，再讓負面狀態本身成為傷口。",
    generic = false,
    allow_random = true,
}

local function detrimentalCount(target)
    local nb = 0
    for eff_id, p in pairs(target.tmp or {}) do
        local e = target.tempeffect_def[eff_id]
        if e and e.status == "detrimental" and e.type ~= "other" then nb = nb + 1 end
    end
    return nb
end

newTalent {
    name = "惡眼",
    short_name = "CP_EVIL_EYE",
    image = "talents/curse_of_defenselessness.png",
    type = { "spell/hexcraft", 1 },
    mode = "activated",
    points = 5,
    mana = 14,
    cooldown = 8,
    range = 7,
    requires_target = true,
    is_spell = true,
    tactical = { DISABLE = 2 },
    getAtk = function(self, t) return math.floor(self:combatTalentSpellDamage(t, 8, 30)) end,
    getSave = function(self, t) return math.floor(self:combatTalentSpellDamage(t, 6, 24)) end,
    getDuration = function(self, t) return math.floor(self:combatTalentScale(t, 4, 7, 0.75)) end,
    target = function(self, t) return { type = "bolt", range = self:getTalentRange(t), talent = t } end,
    action = function(self, t)
        local tg = self:getTalentTarget(t)
        local x, y, target = self:getTarget(tg)
        if not target or not self:canProject(tg, x, y) then return nil end
        target:setEffect(target.EFF_CP_EVIL_EYE, t.getDuration(self, t), {
            atk = t.getAtk(self, t),
            save = t.getSave(self, t),
            apply_power = self:combatSpellpower(),
        })
        game:playSoundNear(self, "talents/spell_generic")
        return true
    end,
    info = function(self, t)
        return ("以惡眼詛咒目標 %d 回合，使其命中降低 %d，物理/法術/精神豁免降低 %d。"):
            format(t.getDuration(self, t), t.getAtk(self, t), t.getSave(self, t))
    end,
}

newTalent {
    name = "針偶",
    short_name = "CP_PIN_DOLL",
    image = "talents/curse_of_vulnerability.png",
    type = { "spell/hexcraft", 2 },
    mode = "activated",
    points = 5,
    mana = 18,
    cooldown = 10,
    range = 7,
    requires_target = true,
    is_spell = true,
    tactical = { DISABLE = 1, ATTACK = 1 },
    getPower = function(self, t) return math.floor(self:combatTalentScale(t, 15, 38, 0.75)) end,
    getDuration = function(self, t) return math.floor(self:combatTalentScale(t, 4, 6, 0.75)) end,
    target = function(self, t) return { type = "bolt", range = self:getTalentRange(t), talent = t } end,
    action = function(self, t)
        local tg = self:getTalentTarget(t)
        local x, y, target = self:getTarget(tg)
        if not target or not self:canProject(tg, x, y) then return nil end
        target:setEffect(target.EFF_CP_PIN_DOLL, t.getDuration(self, t), {
            src = self,
            power = t.getPower(self, t),
            apply_power = self:combatSpellpower(),
        })
        return true
    end,
    info = function(self, t)
        return ("以針偶標記目標 %d 回合。你對目標造成的毒、自然、暗影傷害提高 %d%%。"):
            format(t.getDuration(self, t), t.getPower(self, t))
    end,
}

newTalent {
    name = "三重咒",
    short_name = "CP_TRIPLE_CURSE",
    image = "talents/curse_of_death.png",
    type = { "spell/hexcraft", 3 },
    mode = "activated",
    points = 5,
    mana = 28,
    cooldown = 14,
    range = 7,
    radius = 2,
    requires_target = true,
    is_spell = true,
    tactical = { DISABLE = 3 },
    getAtk = function(self, t) return math.floor(self:combatTalentSpellDamage(t, 5, 20)) end,
    getSave = function(self, t) return math.floor(self:combatTalentSpellDamage(t, 4, 16)) end,
    getDuration = function(self, t) return math.floor(self:combatTalentScale(t, 3, 5, 0.75)) end,
    target = function(self, t)
        return { type = "ball", range = self:getTalentRange(t), radius = self:getTalentRadius(t), friendlyfire = false, talent = t }
    end,
    action = function(self, t)
        local tg = self:getTalentTarget(t)
        local x, y = self:getTarget(tg)
        if not x or not y then return nil end
        self:project(tg, x, y, function(px, py)
            local a = game.level.map(px, py, Map.ACTOR)
            if a and self:reactionToward(a) < 0 then
                a:setEffect(a.EFF_CP_EVIL_EYE, t.getDuration(self, t), {
                    atk = t.getAtk(self, t),
                    save = t.getSave(self, t),
                    apply_power = self:combatSpellpower(),
                })
            end
        end)
        game.level.map:particleEmitter(x, y, self:getTalentRadius(t), "circle", {oversize = 0.7, a = 80, appear = 8, speed = 0, img = "darkness_circle", radius = self:getTalentRadius(t)})
        return true
    end,
    info = function(self, t)
        return ("對半徑 %d 範圍施加較弱的惡眼 %d 回合，使敵人命中降低 %d，豁免降低 %d。"):
            format(self:getTalentRadius(t), t.getDuration(self, t), t.getAtk(self, t), t.getSave(self, t))
    end,
}

newTalent {
    name = "黑月契印",
    short_name = "CP_BLACK_MOON_SEAL",
    image = "talents/moonlight_ray.png",
    type = { "spell/hexcraft", 4 },
    mode = "activated",
    points = 5,
    mana = 34,
    cooldown = 16,
    range = 7,
    requires_target = true,
    is_spell = true,
    tactical = { ATTACK = { DARKNESS = 3 } },
    getDamage = function(self, t) return self:combatTalentSpellDamage(t, 45, 220) end,
    getPerEffect = function(self, t) return self:combatTalentScale(t, 0.10, 0.22, 0.75) end,
    target = function(self, t) return { type = "bolt", range = self:getTalentRange(t), talent = t } end,
    action = function(self, t)
        local tg = self:getTalentTarget(t)
        local x, y, target = self:getTarget(tg)
        if not target or not self:canProject(tg, x, y) then return nil end
        local mult = 1 + detrimentalCount(target) * t.getPerEffect(self, t)
        self:project(tg, x, y, DamageType.DARKNESS, self:spellCrit(t.getDamage(self, t) * mult))
        game:playSoundNear(self, "talents/dark")
        return true
    end,
    info = function(self, t)
        return ("以黑月契印造成 %0.1f 暗影傷害。目標每有 1 個負面效果，傷害提高 %d%%。"):
            format(self:damDesc(DamageType.DARKNESS, t.getDamage(self, t)), t.getPerEffect(self, t) * 100)
    end,
}
