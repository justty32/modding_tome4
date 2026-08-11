local Map = require "engine.Map"

newTalentType {
    type = "technique/wolf-dance",
    name = "狼劍舞",
    description = "以雙手重刃與副手匕首交錯進攻，在短距離突進與前方斬擊中撕裂敵人。",
    generic = false,
    allow_random = true,
}

local function wolfWeapons(self)
    local mh = self:getInven("MAINHAND") and self:getInven("MAINHAND")[1]
    local oh = self:getInven("OFFHAND") and self:getInven("OFFHAND")[1]
    if not mh or not oh then return nil end
    if not mh.twohanded then return nil end
    if oh.type ~= "weapon" or oh.subtype ~= "dagger" then return nil end
    return mh, oh
end

local function requireWolfWeapons(self, silent)
    if wolfWeapons(self) then return true end
    if not silent then game.logPlayer(self, "你需要以雙手武器作主手，並在副手持匕首。") end
    return false
end

local function clawMult(self)
    local eff = self:hasEffect(self.EFF_CP_SWIFT_CLAW)
    if eff then return 1 + eff.power / 100 end
    return 1
end

local function consumeClaw(self)
    if self:hasEffect(self.EFF_CP_SWIFT_CLAW) then self:removeEffect(self.EFF_CP_SWIFT_CLAW) end
end

local function frenzyReduction(self)
    local eff = self:hasEffect(self.EFF_CP_WOLF_FRENZY)
    if eff then return eff.power / 100 end
    return 0
end

local function danceCooldown(self, base)
    return math.max(1, math.ceil(base * (1 - frenzyReduction(self))))
end

local function danceStamina(self, base)
    return math.max(0, math.ceil(base * (1 - frenzyReduction(self))))
end

local function stepToward(self, x, y)
    local dx = util.bound(x - self.x, -1, 1)
    local dy = util.bound(y - self.y, -1, 1)
    local nx, ny = self.x + dx, self.y + dy
    if nx == x and ny == y then return true end
    if game.level.map:checkEntity(nx, ny, Map.TERRAIN, "block_move", self) then return false end
    if game.level.map(nx, ny, Map.ACTOR) then return false end
    return self:move(nx, ny, true)
end

newTalent {
    name = "狼襲",
    short_name = "CP_WOLF_STRIKE",
    image = "talents/rush.png",
    type = { "technique/wolf-dance", 1 },
    mode = "activated",
    points = 5,
    cooldown = function(self, t) return danceCooldown(self, 3) end,
    stamina = function(self, t) return danceStamina(self, 18) end,
    range = 2,
    requires_target = true,
    is_melee = true,
    tactical = { ATTACK = { weapon = 1.5 }, CLOSEIN = 1 },
    on_pre_use = function(self, t, silent)
        if self:attr("never_move") then return false end
        return requireWolfWeapons(self, silent)
    end,
    getDamage = function(self, t) return self:combatTalentWeaponDamage(t, 1.05, 1.35) end,
    target = function(self, t) return { type = "hit", range = self:getTalentRange(t) } end,
    action = function(self, t)
        local weapon = wolfWeapons(self)
        if not weapon then return nil end
        local tg = self:getTalentTarget(t)
        local x, y, target = self:getTarget(tg)
        if not target or not self:canProject(tg, x, y) then return nil end
        if core.fov.distance(self.x, self.y, x, y) > 2 then return nil end
        if core.fov.distance(self.x, self.y, x, y) > 1 and not stepToward(self, x, y) then return nil end
        local mult = t.getDamage(self, t) * clawMult(self)
        consumeClaw(self)
        self:attackTargetWith(target, weapon.combat, nil, mult)
        return true
    end,
    info = function(self, t)
        return ("向 2 格內的敵人短距離突進，若路徑被敵人或障礙阻擋則失敗，並以主手造成 %d%% 武器傷害。迅疾狼爪可強化此傷害。"):
            format(t.getDamage(self, t) * 100)
    end,
}

newTalent {
    name = "狼之撕咬",
    short_name = "CP_WOLF_BITE",
    image = "talents/fearless_cleave.png",
    type = { "technique/wolf-dance", 2 },
    mode = "activated",
    points = 5,
    cooldown = function(self, t) return danceCooldown(self, 7) end,
    stamina = function(self, t) return danceStamina(self, 30) end,
    range = 1,
    requires_target = true,
    is_melee = true,
    tactical = { ATTACKAREA = { weapon = 2 } },
    on_pre_use = function(self, t, silent)
        if self:attr("never_move") then return false end
        return requireWolfWeapons(self, silent)
    end,
    getDamage = function(self, t) return self:combatTalentWeaponDamage(t, 0.75, 1.05) end,
    target = function(self, t) return { type = "hit", range = 1, nolock = true } end,
    action = function(self, t)
        local weapon = wolfWeapons(self)
        if not weapon then return nil end
        local tg = self:getTalentTarget(t)
        local x, y = self:getTarget(tg)
        if not x or not y then return nil end
        local dx = util.bound(x - self.x, -1, 1)
        local dy = util.bound(y - self.y, -1, 1)
        if dx == 0 and dy == 0 then return nil end
        stepToward(self, x, y)
        local mult = t.getDamage(self, t) * clawMult(self)
        consumeClaw(self)
        for dist = 1, 3 do
            local tx, ty = self.x + dx * dist, self.y + dy * dist
            local target = game.level.map(tx, ty, Map.ACTOR)
            if target and self:reactionToward(target) < 0 then
                self:attackTargetWith(target, weapon.combat, nil, mult)
                if not target.dead then self:attackTargetWith(target, weapon.combat, nil, mult) end
            end
            if game.level.map:checkEntity(tx, ty, Map.TERRAIN, "block_move", self) then break end
        end
        return true
    end,
    info = function(self, t)
        return ("向指定方向前進 1 格，然後對前方 3 格內敵人造成兩段各 %d%% 的主手武器傷害。迅疾狼爪可強化此傷害。"):
            format(t.getDamage(self, t) * 100)
    end,
}

newTalent {
    name = "迅疾狼爪",
    short_name = "CP_SWIFT_WOLF_CLAW",
    image = "talents/dual_strike.png",
    type = { "technique/wolf-dance", 3 },
    mode = "activated",
    points = 5,
    cooldown = function(self, t) return danceCooldown(self, 3) end,
    stamina = function(self, t) return danceStamina(self, 10) end,
    range = 1,
    requires_target = true,
    is_melee = true,
    tactical = { ATTACK = { offhand = 1 }, BUFF = 1 },
    on_pre_use = function(self, t, silent) return requireWolfWeapons(self, silent) end,
    getDamage = function(self, t) return self:combatTalentWeaponDamage(t, 0.55, 0.85) end,
    getBuff = function(self, t) return math.floor(self:combatTalentScale(t, 18, 45, 0.75)) end,
    target = function(self, t) return { type = "hit", range = 1 } end,
    action = function(self, t)
        local _, offweapon = wolfWeapons(self)
        if not offweapon then return nil end
        local tg = self:getTalentTarget(t)
        local x, y, target = self:getTarget(tg)
        if not target or not self:canProject(tg, x, y) then return nil end
        self:attackTargetWith(target, offweapon.combat, nil, t.getDamage(self, t))
        if not target.dead then self:attackTargetWith(target, offweapon.combat, nil, t.getDamage(self, t)) end
        self:setEffect(self.EFF_CP_SWIFT_CLAW, 1, { power = t.getBuff(self, t) })
        return true
    end,
    info = function(self, t)
        return ("以副手匕首攻擊相鄰敵人兩次，每次造成 %d%% 副手武器傷害，並使下一個狼劍舞技能傷害提高 %d%%。"):
            format(t.getDamage(self, t) * 100, t.getBuff(self, t))
    end,
}

newTalent {
    name = "狼之狂暴",
    short_name = "CP_WOLF_FRENZY",
    image = "talents/greater_weapon_focus.png",
    type = { "technique/wolf-dance", 4 },
    mode = "activated",
    points = 5,
    stamina = 18,
    cooldown = 28,
    no_energy = true,
    tactical = { BUFF = 2 },
    getDuration = function(self, t) return math.floor(self:combatTalentScale(t, 4, 7, 0.75)) end,
    getReduction = function(self, t) return math.floor(self:combatTalentLimit(t, 45, 18, 35)) end,
    action = function(self, t)
        self:setEffect(self.EFF_CP_WOLF_FRENZY, t.getDuration(self, t), { power = t.getReduction(self, t) })
        return true
    end,
    info = function(self, t)
        return ("進入狼之狂暴 %d 回合。期間狼劍舞技能冷卻與體力消耗降低 %d%%。"):
            format(t.getDuration(self, t), t.getReduction(self, t))
    end,
}
