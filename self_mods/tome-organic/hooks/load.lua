local class = require "engine.class"
local ActorTalents = require "engine.interface.ActorTalents"
local Organic

local function ensurePlayer()
    local p = game and game.player
    if not p and game and game.party and game.getPlayer then p = game:getPlayer(true) end
    if p and p.learnTalentType then return Organic.ensure(p) end
end

local function starterDraught()
    local p = game and game.player
    if not (p and game.zone and game.level) then return end
    local s = Organic.ensure(p)
    if s.starter_draught then return end
    local o = game.zone:makeEntityByName(game.level, "object", "ORGANIC_FIELD_INSIGHT_DRAUGHT", true)
    if not o then return end
    o:identify(true)
    local added = p:addObject(p.INVEN_INVEN, o)
    if added then s.starter_draught = true end
end

class:bindHook("ToME:load", function()
    ActorTalents:loadDefinition("/data-organic/talents/organic/herbalism.lua")
    Organic = dofile("/data-organic/lib/organic.lua")
    local valid = Organic.validate()
    local count, defs = #Organic.catalog(), true
    for _, n in ipairs(Organic.catalog()) do
        local tid = Organic.tidFor(n.short_name)
        if not tid or not ActorTalents.talents_def[tid] then defs = false end
    end
    local ok_actor, Actor = pcall(require, "mod.class.Actor")
    print(("[ORGANIC] selfcheck catalog_9 = %s"):format(valid and count == 9 and "OK" or "FAIL"))
    print(("[ORGANIC] selfcheck talent_defs = %s"):format(defs and "OK" or "FAIL"))
    print(("[ORGANIC] selfcheck own_tree = %s"):format(ActorTalents.talents_types_def[Organic.TREE] and "OK" or "FAIL"))
    print(("[ORGANIC] selfcheck practice_superload = %s"):format(ok_actor and Actor.__organic_practice_superload and "OK" or "FAIL"))
    print(("[ORGANIC] selfcheck brew_object_file = %s"):format(fs.exists("/data-organic/general/objects/organic-potions.lua") and "OK" or "FAIL"))
    print("[ORGANIC] hook complete")
end)

class:bindHook("Entity:loadList", function(self, data)
    if data.file == "/data/general/objects/potions.lua" then
        self:loadList("/data-organic/general/objects/organic-potions.lua",
            data.no_default, data.res, data.mod, data.loaded)
    end
end)

class:bindHook("ToME:run", function() if Organic then ensurePlayer(); starterDraught() end end)
class:bindHook("ToME:birthDone", function() ensurePlayer(); starterDraught() end)
class:bindHook("Game:changeLevel", function() if Organic then ensurePlayer(); starterDraught() end end)

class:bindHook("Game:alterGameMenu", function(self, data)
    table.insert(data.menu, 2, {
        "Consult the herbal mentor",
        function()
            data.unregister()
            local p = game.player
            Organic.ensure(p)
            local ok, why = Organic.growNext(p, "mentor")
            if not ok then game.logPlayer(p, "The mentor has no ready lesson for you (%s).", why) end
        end,
    })
end)
