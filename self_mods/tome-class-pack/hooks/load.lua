local class = require "engine.class"
local ActorTalents = require "engine.interface.ActorTalents"
local ActorTemporaryEffects = require "engine.interface.ActorTemporaryEffects"
local ActorResource = require "engine.interface.ActorResource"
local Birther = require "engine.Birther"

class:bindHook("ToME:load", function(self, data)
    _G.__runewright_resonance = dofile("/data-class-pack/lib/resonance.lua")

    ActorTalents:loadDefinition("/data-class-pack/talents/misc/pool.lua")
    dofile("/data-class-pack/resources.lua")

    ActorTemporaryEffects:loadDefinition("/data-class-pack/runewright_timed_effects.lua")
    ActorTemporaryEffects:loadDefinition("/data-class-pack/class_pack_timed_effects.lua")

    ActorTalents:loadDefinition("/data-class-pack/talents/spells/runecraft.lua")
    ActorTalents:loadDefinition("/data-class-pack/talents/spells/runic-mastery.lua")
    ActorTalents:loadDefinition("/data-class-pack/talents/spells/inscription-lore.lua")
    ActorTalents:loadDefinition("/data-class-pack/talents/spells/futhark-freyr/init.lua")
    ActorTalents:loadDefinition("/data-class-pack/talents/spells/futhark-heimdall/init.lua")
    ActorTalents:loadDefinition("/data-class-pack/talents/spells/futhark-tyr.lua")

    ActorTalents:loadDefinition("/data-class-pack/talents/spells/herbalism.lua")
    ActorTalents:loadDefinition("/data-class-pack/talents/spells/hexcraft.lua")
    ActorTalents:loadDefinition("/data-class-pack/talents/spells/cauldron.lua")

    ActorTalents:loadDefinition("/data-class-pack/talents/techniques/wolf-blood.lua")
    ActorTalents:loadDefinition("/data-class-pack/talents/techniques/wolf-dance.lua")

    -- ---------------------------------------------------------------------
    -- 薩滿（Shaman）
    --
    -- 樹是一棵一棵交付的（工作流 wf/workflows/class-and-talents/），所以這裡
    -- **容忍缺檔**：只載入已經存在的樹，並在最後把 birth descriptor 裡
    -- 指到未註冊技能樹的項目剪掉。這樣半套狀態下 addon 仍然載得起來、建得出角色，
    -- 不會因為某一棵樹還沒到就整包炸掉。
    -- ---------------------------------------------------------------------
    local shaman_trees = {
        "spirit-sky", "spirit-sea", "spirit-forest", "spirit-waste", "spirit-desert",
        "spirit-high", "totem-war", "totem-peace", "totem-nature", "war-song",
    }
    local shaman_loaded = {}
    for _, name in ipairs(shaman_trees) do
        local path = "/data-class-pack/talents/gifts/" .. name .. ".lua"
        if fs.exists(path) then
            ActorTalents:loadDefinition(path)
            shaman_loaded[#shaman_loaded + 1] = name
        end
    end
    ActorTemporaryEffects:loadDefinition("/data-class-pack/shaman_timed_effects.lua")

    Birther:loadDefinition("/data-class-pack/birth/classes/esoterica.lua")
    Birther:loadDefinition("/data-class-pack/birth/classes/shaman.lua")

    -- 剪掉尚未註冊的技能樹，並補上起手天賦（同樣只補存在的）。
    local shaman = Birther:getBirthDescriptor("subclass", "Shaman")
    if shaman then
        for tt in pairs(shaman.talents_types) do
            if not ActorTalents.talents_types_def[tt] then shaman.talents_types[tt] = nil end
        end
        for _, sn in ipairs { "CP_SH_BEAR_HIDE", "CP_SH_RAVEN_PECK", "CP_SH_TOTEM_WARCRY", "CP_SH_SONG_MARCH" } do
            local tid = "T_" .. sn
            if ActorTalents[tid] and ActorTalents.talents_def[ActorTalents[tid]] then
                shaman.talents[ActorTalents[tid]] = 1
            end
        end
    end

    local talent_probe = {
        ActorTalents.T_RW_ENGRAVE_RUNE,
        ActorTalents.T_RW_RUNIC_MASTERY,
        ActorTalents.T_RW_INSCRIPTION_LORE,
        ActorTalents.T_RW_FEHU,
        ActorTalents.T_RW_HAGALAZ,
        ActorTalents.T_RW_OTHALA,
        ActorTalents.T_WITCH_BREW,
        ActorTalents.T_CP_EVIL_EYE,
        ActorTalents.T_CP_BOILING_CAULDRON,
        ActorTalents.T_CP_WOLF_STANCE,
        ActorTalents.T_CP_WOLF_STRIKE,
    }
    local talents_ok = true
    for _, tid in ipairs(talent_probe) do
        if not (tid and ActorTalents.talents_def[tid]) then talents_ok = false end
    end

    local class_ok = Birther:getBirthDescriptor("class", "Esoterica") ~= nil
    local subclass_ok = true
    for _, name in ipairs { "Runewright", "Witch", "Wolfblood Dancer", "Shaman" } do
        if not Birther:getBirthDescriptor("subclass", name) then subclass_ok = false end
    end

    -- 薩滿骨架自檢：共用 API 掛上了沒、descriptor 有沒有被 Esoterica 收，
    -- 以及目前到貨幾棵樹（0 是合法狀態，樹是一棵一棵交付的）。
    local Actor = require "mod.class.Actor"
    local shaman_api_ok = true
    for _, m in ipairs { "shamanSpiritTypes", "shamanSpiritLevels", "shamanTotems",
                         "shamanCanPlaceTotem", "shamanSetupSummon", "shamanCheckMaxSummon" } do
        if type(Actor[m]) ~= "function" then shaman_api_ok = false end
    end
    local eso = Birther:getBirthDescriptor("class", "Esoterica")
    local shaman_allowed = eso and eso.descriptor_choices.subclass.Shaman == "allow"

    local world_ok = true
    for _, world in ipairs { "Maj'Eyal", "Infinite", "Arena" } do
        local w = Birther:getBirthDescriptor("world", world)
        if not w or w.descriptor_choices.class.Esoterica ~= "allow" then world_ok = false end
    end

    local board_ok = pcall(require, "mod.dialogs.RunewrightRuneBoard")
        and ActorTalents.talents_def[ActorTalents.T_RW_RUNEBOARD] ~= nil
        and type(_G.__runewright_resonance.diff) == "function"
        and type(_G.__runewright_resonance.withReplacement) == "function"

    local checks = {
        { "class", class_ok },
        { "subclasses", subclass_ok },
        { "worlds", world_ok },
        { "resource", ActorResource.resources_def.runecharge ~= nil },
        { "effects", ActorTemporaryEffects.tempeffect_def.EFF_RW_INHERITANCE ~= nil and ActorTemporaryEffects.tempeffect_def.EFF_CP_WOLF_FRENZY ~= nil },
        { "talents", talents_ok },
        { "runeboard", board_ok },
        { "shaman_api", shaman_api_ok },
        { "shaman_birth", shaman_allowed },
    }
    for _, c in ipairs(checks) do
        print(("[CLASS-PACK] selfcheck %s = %s"):format(c[1], c[2] and "OK" or "FAIL"))
    end
    print(("[CLASS-PACK] shaman trees loaded = %d/%d (%s)"):format(
        #shaman_loaded, #shaman_trees,
        #shaman_loaded > 0 and table.concat(shaman_loaded, ",") or "尚無"))
    print("[CLASS-PACK] hook complete")
end)

class:bindHook("Game:alterGameMenu", function(self, data)
    local p = game.player
    if not p or not p.knowTalent or not p:knowTalent(p.T_RUNE_CHARGE_POOL) then return end
    table.insert(data.menu, 1, { "符文盤", function()
        data.unregister()
        game:registerDialog(require("mod.dialogs.RunewrightRuneBoard").new(p))
    end })
end)
