-- 載入工匠天賦、教給每個新角色、自報 selfcheck。
local class = require "engine.class"
local ActorTalents = require "engine.interface.ActorTalents"
local PartyIngredients = require "mod.class.interface.PartyIngredients"

local GRANT = {
    "T_CR_IMBUE", "T_CR_TRANSMUTE", "T_CR_BREWING_BOOK", "T_CR_BREW_FORAGE", "T_CR_BREW_DISTILL",
    "T_CR_BREW_RESTORATIVE", "T_CR_BREW_CLARITY", "T_CR_BREW_VIGOR", "T_CR_BREW_BALM", "T_CR_BREW_EMBER", "T_CR_BREW_AMBROSIA",
}
local POTIONS = "/data/general/objects/potions.lua"

local function grant(p)
    if not p then return end
    for _, tn in ipairs(GRANT) do
        local tid = ActorTalents[tn]
        if tid and not p:knowTalent(tid) then p:learnTalent(tid, true, nil, { no_unlearn = true }) end
    end
    if game.party and _G.__crafting_brewing then _G.__crafting_brewing.ensure(game.party) end
end

class:bindHook("ToME:load", function(self, data)
    _G.__crafting_brewing = dofile("/data-crafting/lib/brewing.lua")
    PartyIngredients:loadDefinition("/data-crafting/ingredients/brewing.lua")
    ActorTalents:loadDefinition("/data-crafting/talents/spells/crafting.lua")
    ActorTalents:loadDefinition("/data-crafting/talents/spells/brewing.lua")
    local ok = true
    for _, tn in ipairs(GRANT) do
        local defd = ActorTalents.talents_def[ActorTalents[tn]] ~= nil
        if not defd then ok = false end
        print(("[CRAFTING] selfcheck %s = %s"):format(tn, defd and "OK" or "FAIL"))
    end
    local brew_ok, n = _G.__crafting_brewing.selfcheck()
    print(("[CRAFTING] selfcheck brewing_recipes_%d = %s"):format(n, brew_ok and "OK" or "FAIL"))
    print("[CRAFTING] hook complete")
end)

-- 讓釀造產物跟原版 BASE_POTION 在同一張 object list，無 DLC runtime dependency。
class:bindHook("Entity:loadList", function(self, data)
    if data.file == POTIONS then
        self:loadList("/data-crafting/general/objects/brews.lua", data.no_default, data.res, data.mod, data.loaded)
    end
end)

-- 每個新角色建好後自動取得工匠介面（不花技能點、不可遺忘）。
class:bindHook("ToME:birthDone", function(self, data)
    local p = game and game.player
    if p and p.learnTalent then grant(p) end
end)

-- Escape 選單讓既有存檔第一次開啟時也完成釀造冊初始化。
class:bindHook("Game:alterGameMenu", function(self, data)
    local p = game and game.player
    if not (p and _G.__crafting_brewing) then return end
    table.insert(data.menu, 1, { "釀造冊", function()
        grant(p)
        local tid = ActorTalents.T_CR_BREWING_BOOK
        if tid then p:forceUseTalent(tid, {ignore_energy=true}) end
    end })
    table.insert(data.menu, 2, { "向工坊教官索取圖紙", function() grant(p); _G.__crafting_brewing.giveSchematic(p) end })
end)
