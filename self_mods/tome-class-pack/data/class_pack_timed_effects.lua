local DamageType = require "engine.DamageType"

newEffect {
    name = "CP_EVIL_EYE",
    desc = "惡眼",
    long_desc = function(self, eff)
        return ("目標被惡眼注視，命中 -%d，物理/法術/精神豁免 -%d。"):format(eff.atk, eff.save)
    end,
    type = "magical",
    subtype = { curse = true },
    status = "detrimental",
    parameters = { atk = 10, save = 10 },
    on_gain = function(self, err) return "#Target# 被惡眼注視。", "+惡眼" end,
    on_lose = function(self, err) return "#Target# 擺脫了惡眼。", "-惡眼" end,
    activate = function(self, eff)
        self:effectTemporaryValue(eff, "combat_atk", -eff.atk)
        self:effectTemporaryValue(eff, "combat_physresist", -eff.save)
        self:effectTemporaryValue(eff, "combat_spellresist", -eff.save)
        self:effectTemporaryValue(eff, "combat_mentalresist", -eff.save)
    end,
}

newEffect {
    name = "CP_PIN_DOLL",
    desc = "針偶",
    long_desc = function(self, eff)
        return ("目標被針偶標記，承受來自施術者的毒、自然、暗影傷害提高 %d%%。"):format(eff.power)
    end,
    type = "magical",
    subtype = { curse = true },
    status = "detrimental",
    parameters = { power = 15, src = nil },
    on_gain = function(self, err) return "#Target# 的影子被針線縫住。", "+針偶" end,
    on_lose = function(self, err) return "#Target# 身上的針線斷裂。", "-針偶" end,
}

newEffect {
    name = "CP_SWIFT_CLAW",
    desc = "迅疾狼爪",
    long_desc = function(self, eff)
        return ("下一個狼劍舞技能造成的傷害提高 %d%%。"):format(eff.power)
    end,
    type = "physical",
    subtype = { tactic = true },
    status = "beneficial",
    parameters = { power = 20 },
    on_gain = function(self, err) return "#Target# 的副手匕首撕開破綻。", "+狼爪" end,
    on_lose = function(self, err) return "#Target# 的狼爪節奏消散。", "-狼爪" end,
}

newEffect {
    name = "CP_ASHEN_WOLF_BLOOD",
    desc = "灰燼狼血",
    long_desc = function(self, eff)
        return ("狼血正在燃燒：每回合失去 %d 生命與 %d 體力，物理強度 +%d，速度 +%d%%，近戰命中附帶 %0.1f 火焰傷害。"):
            format(eff.life, eff.stamina, eff.power, eff.speed * 100, eff.fire)
    end,
    type = "physical",
    subtype = { fire = true, tactic = true },
    status = "beneficial",
    parameters = { life = 4, stamina = 2, power = 8, speed = 0.05, fire = 8 },
    on_gain = function(self, err) return "#Target# 的狼血化作灰燼火光。", "+灰燼狼血" end,
    on_lose = function(self, err) return "#Target# 的灰燼狼血冷卻下來。", "-灰燼狼血" end,
    activate = function(self, eff)
        self:effectTemporaryValue(eff, "combat_dam", eff.power)
        self:effectTemporaryValue(eff, "global_speed_add", eff.speed)
    end,
    callbackOnActBase = function(self, eff)
        if self.dead then return end
        if self:getStamina() < eff.stamina then
            self:removeEffect(self.EFF_CP_ASHEN_WOLF_BLOOD)
            return
        end
        self:incStamina(-eff.stamina)
        self:takeHit(eff.life, self)
    end,
    callbackOnMeleeAttack = function(self, eff, target, hitted, crit, weapon, damtype, mult, dam)
        if hitted and target and self:reactionToward(target) < 0 then
            DamageType:get(DamageType.FIRE).projector(self, target.x, target.y, DamageType.FIRE, eff.fire)
        end
    end,
}

newEffect {
    name = "CP_WOLF_FRENZY",
    desc = "狼之狂暴",
    long_desc = function(self, eff)
        return ("狼劍舞技能的冷卻與體力消耗降低 %d%%。"):format(eff.power)
    end,
    type = "physical",
    subtype = { tactic = true },
    status = "beneficial",
    parameters = { power = 20 },
    on_gain = function(self, err) return "#Target# 進入狼之狂暴。", "+狼之狂暴" end,
    on_lose = function(self, err) return "#Target# 的狼之狂暴平息。", "-狼之狂暴" end,
}
