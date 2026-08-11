local DamageType = require "engine.DamageType"
local Map = require "engine.Map"

newTalentType {
    type = "technique/wolf-blood",
    name = "狼血",
    description = "以狼血誓約承受異常的持武姿態，並在同伴與燃血中取得力量。",
    generic = false,
    allow_random = true,
}

local function packAllies(self, radius)
    radius = radius or 5
    local found = 0
    core.fov.calc_circle(self.x, self.y, game.level.map.w, game.level.map.h, radius, function() return false end, function(_, x, y)
        local a = game.level.map(x, y, Map.ACTOR)
        if a and a ~= self and self:reactionToward(a) >= 0 then found = found + 1 end
    end, nil)
    return found
end

newTalent {
    name = "狼血誓約",
    short_name = "CP_WOLF_BLOOD_OATH",
    image = "talents/bloodbath.png",
    type = { "technique/wolf-blood", 1 },
    mode = "passive",
    points = 5,
    getStat = function(self, t) return math.floor(self:combatTalentScale(t, 1, 5, 0.75)) end,
    getPower = function(self, t) return math.floor(self:combatTalentScale(t, 4, 18, 0.75)) end,
    passives = function(self, t, p)
        self:talentTemporaryValue(p, "inc_stats", {
            [self.STAT_STR] = t.getStat(self, t),
            [self.STAT_DEX] = t.getStat(self, t),
            [self.STAT_CON] = t.getStat(self, t),
        })
        self:talentTemporaryValue(p, "combat_dam", t.getPower(self, t))
    end,
    info = function(self, t)
        return ("狼血改造你的筋骨。力量、敏捷、體質提高 %d，物理強度提高 %d。"):
            format(t.getStat(self, t), t.getPower(self, t))
    end,
}

newTalent {
    name = "狼之架勢",
    short_name = "CP_WOLF_STANCE",
    image = "talents/reaving_combat.png",
    type = { "technique/wolf-blood", 2 },
    mode = "passive",
    points = 5,
    passives = function(self, t, p)
        self:talentTemporaryValue(p, "allow_any_dual_weapons", 1)
        self:talentTemporaryValue(p, "allow_mainhand_2h_in_1h", 1)
        self:talentTemporaryValue(p, "allow_mainhand_2h_in_1h_no_penalty", 1)
    end,
    info = function(self, t)
        return "你能以雙手武器作為主手，並在副手持用匕首。此架勢不增加累贅度。"
    end,
}

newTalent {
    name = "獵群記憶",
    short_name = "CP_PACK_MEMORY",
    image = "talents/track.png",
    type = { "technique/wolf-blood", 3 },
    mode = "passive",
    points = 5,
    getSave = function(self, t) return math.floor(self:combatTalentScale(t, 8, 28, 0.75)) end,
    getRegen = function(self, t) return self:combatTalentScale(t, 0.4, 1.8, 0.75) end,
    callbackOnActBase = function(self, t)
        local active = packAllies(self, 5) > 0
        if active and not self.__cp_pack_memory_tv then
            self.__cp_pack_memory_tv = {
                self:addTemporaryValue("combat_physresist", t.getSave(self, t)),
                self:addTemporaryValue("stamina_regen", t.getRegen(self, t)),
            }
        elseif not active and self.__cp_pack_memory_tv then
            self:removeTemporaryValue("combat_physresist", self.__cp_pack_memory_tv[1])
            self:removeTemporaryValue("stamina_regen", self.__cp_pack_memory_tv[2])
            self.__cp_pack_memory_tv = nil
        end
    end,
    info = function(self, t)
        return ("若半徑 5 內有友方單位，你的物理豁免提高 %d，體力恢復提高 %0.1f。"):
            format(t.getSave(self, t), t.getRegen(self, t))
    end,
}

newTalent {
    name = "灰燼狼血",
    short_name = "CP_ASHEN_WOLF_BLOOD",
    image = "talents/burning_wake.png",
    type = { "technique/wolf-blood", 4 },
    mode = "activated",
    points = 5,
    stamina = 20,
    cooldown = 24,
    no_energy = true,
    tactical = { BUFF = 2 },
    getDuration = function(self, t) return math.floor(self:combatTalentScale(t, 5, 8, 0.75)) end,
    getLifeCost = function(self, t) return math.floor(self:combatTalentScale(t, 4, 10, 0.75)) end,
    getStaminaCost = function(self, t) return math.floor(self:combatTalentScale(t, 2, 6, 0.75)) end,
    getPower = function(self, t) return math.floor(self:combatTalentScale(t, 8, 25, 0.75)) end,
    getSpeed = function(self, t) return self:combatTalentLimit(t, 0.18, 0.05, 0.14) end,
    getFire = function(self, t) return self:combatTalentPhysicalDamage(t, 8, 45) end,
    action = function(self, t)
        self:setEffect(self.EFF_CP_ASHEN_WOLF_BLOOD, t.getDuration(self, t), {
            life = t.getLifeCost(self, t),
            stamina = t.getStaminaCost(self, t),
            power = t.getPower(self, t),
            speed = t.getSpeed(self, t),
            fire = t.getFire(self, t),
        })
        game:playSoundNear(self, "talents/fire")
        return true
    end,
    info = function(self, t)
        return ("點燃狼血 %d 回合。每回合失去 %d 生命與 %d 體力；期間物理強度提高 %d，速度提高 %d%%，近戰命中附帶 %0.1f 火焰傷害。"):
            format(t.getDuration(self, t), t.getLifeCost(self, t), t.getStaminaCost(self, t),
                t.getPower(self, t), t.getSpeed(self, t) * 100, self:damDesc(DamageType.FIRE, t.getFire(self, t)))
    end,
}
