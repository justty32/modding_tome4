local ActorTalents = rawget(_G, "ORGANIC_TEST_TALENTS") or require "engine.interface.ActorTalents"
local catalog = rawget(_G, "ORGANIC_TEST_CATALOG") or dofile("/data-organic/catalog/herbalism.lua")

local M = { TREE = "organic/herbalism", VERSION = 1, PRACTICE_GOAL = 3 }
local by_name = {}
for _, node in ipairs(catalog) do
    by_name[node.short_name] = node
end

local function nodeName(id)
    if type(id) ~= "string" then
        local def = ActorTalents.talents_def[id]
        return def and def.short_name or nil
    end
    return id:gsub("^T_", "")
end

local function allowed(node, source)
    for _, v in ipairs(node.grow.sources or {}) do if v == source then return true end end
    return false
end

function M.catalog() return catalog end
function M.node(id) return by_name[nodeName(id)] end
function M.tidFor(id)
    local short = nodeName(id)
    return short and ActorTalents["T_" .. short] or nil
end
function M.isGrown(actor, id)
    return actor.organic and actor.organic.grown and actor.organic.grown[nodeName(id)] ~= nil
end

function M.validate()
    if #catalog < 8 or #catalog > 10 then return nil, "catalog size" end
    local seen = {}
    for _, n in ipairs(catalog) do
        if seen[n.short_name] or not n.short_name:match("^OG_HERB_[A-Z0-9_]+$") then return nil, "node id" end
        seen[n.short_name] = true
        local g = n.grow
        if not g or (g.cost ~= "free" and g.cost ~= "point") then return nil, "cost" end
        if g.visibility ~= "guide" and g.visibility ~= "mystery" then return nil, "visibility" end
        if not g.sources or #g.sources == 0 then return nil, "sources" end
        for _, s in ipairs(g.sources) do
            if s ~= "brew" and s ~= "mentor" and s ~= "practice" then return nil, "source" end
        end
    end
    for _, n in ipairs(catalog) do
        for _, seed in ipairs(n.grow.seeds or {}) do if not seen[seed] then return nil, "seed" end end
    end
    return true
end

local function migrate(actor)
    local s = type(actor.organic) == "table" and actor.organic or {}
    s.grown = type(s.grown) == "table" and s.grown or (type(s.nodes) == "table" and s.nodes or {})
    s.progress = type(s.progress) == "table" and s.progress or {}
    s.clues = type(s.clues) == "table" and s.clues or {}
    s.practice = type(s.practice) == "table" and s.practice or {}
    s.nodes, s.version = nil, M.VERSION
    local grown = {}
    for id, source in pairs(s.grown) do
        local clean = nodeName(id)
        if by_name[clean] then
            grown[clean] = allowed(by_name[clean], source) and source or by_name[clean].grow.sources[1]
        end
    end
    s.grown = grown
    local clues = {}
    for id, value in pairs(s.clues) do
        local clean = nodeName(id)
        if by_name[clean] then clues[clean] = value end
    end
    s.clues = clues
    actor.organic = s
    return s
end

function M.ensure(actor)
    if not actor or not actor.learnTalentType then return nil, "not actor" end
    local s = migrate(actor)
    actor.__show_special_talents = actor.__show_special_talents or {}
    local current = {}
    for _, node in ipairs(catalog) do
        local tid = M.tidFor(node.short_name)
        if tid then current[tid] = true end
    end
    for tid in pairs(actor.__show_special_talents) do
        if type(tid) == "string" and tid:match("^T_OG_HERB_") and not current[tid] then
            actor.__show_special_talents[tid] = nil
        end
    end
    for tid in pairs(actor.talents or {}) do
        if type(tid) == "string" and tid:match("^T_OG_HERB_") and not current[tid] then
            local vals = actor.talents_learn_vals and actor.talents_learn_vals[tid]
            if vals and vals.__tmpvals and actor.removeTemporaryValue then
                for _, v in ipairs(vals.__tmpvals) do actor:removeTemporaryValue(v[1], v[2]) end
            end
            actor.talents[tid] = nil
            if actor.talents_cd then actor.talents_cd[tid] = nil end
            if actor.sustain_talents then actor.sustain_talents[tid] = nil end
            if actor.talents_learn_vals then actor.talents_learn_vals[tid] = nil end
            for slot, hotkey in pairs(actor.hotkey or {}) do
                if hotkey[1] == "talent" and hotkey[2] == tid then actor.hotkey[slot] = nil end
            end
        end
    end
    actor:learnTalentType(M.TREE, true)
    if actor.getTalentTypeMastery and actor:getTalentTypeMastery(M.TREE) < 1 then
        actor:setTalentTypeMastery(M.TREE, 1.0)
    end
    for _, node in ipairs(catalog) do
        local tid = M.tidFor(node.short_name)
        if tid and (node.grow.visibility == "guide" or s.grown[node.short_name]) then
            actor.__show_special_talents[tid] = true
        end
        if node.grow.visibility == "guide" and not s.grown[node.short_name] then s.clues[node.short_name] = true end
        if tid and s.grown[node.short_name] and node.grow.cost == "free" and ActorTalents.talents_def[tid]
            and not actor:knowTalent(tid) then
            actor:learnTalent(tid, true)
        end
    end
    actor.changed = true
    return s
end

function M.grow(actor, id, source, silent)
    local node = M.node(id)
    if not node then return nil, "unknown-node" end
    if not allowed(node, source) then return nil, "wrong-source" end
    local s, err = M.ensure(actor)
    if not s then return nil, err end
    local tid = M.tidFor(node.short_name)
    if not tid or not ActorTalents.talents_def[tid] then return nil, "unknown-definition" end
    if s.grown[node.short_name] then return nil, "already-grown" end
    for _, seed in ipairs(node.grow.seeds or {}) do
        if not s.grown[seed] then return nil, "missing-seed:" .. seed end
    end
    s.grown[node.short_name] = source
    s.clues[node.short_name] = nil
    actor.__show_special_talents[tid] = true
    if node.grow.cost == "free" and not actor:knowTalent(tid) then
        actor:learnTalent(tid, true)
    end
    actor.changed = true
    if not silent and game and game.logPlayer then
        game.logPlayer(actor, "#LIGHT_GREEN#Organic insight grows: %s (%s).#LAST#", node.name, source)
    end
    return true, node.grow.cost
end

function M.growNext(actor, source, silent)
    local s, err = M.ensure(actor)
    if not s then return nil, err end
    for _, node in ipairs(catalog) do
        if not s.grown[node.short_name] and allowed(node, source) then
            local ready = true
            for _, seed in ipairs(node.grow.seeds or {}) do
                if not s.grown[seed] then ready = false; break end
            end
            if ready then return M.grow(actor, node.short_name, source, silent) end
        end
    end
    return nil, "no-ready-node"
end

function M.isPracticeTalent(ab)
    if not ab or ab.mode ~= "activated" or ab.innate or ab.is_inscription then return false end
    local tt = ab.type and ab.type[1] or ""
    local tac = type(ab.tactical) == "table" and ab.tactical or {}
    return ab.organic_practice == "herbalism" or ab.is_nature or tt:match("^wild%-gift/")
        or tac.HEAL ~= nil or tac.CURE ~= nil
end

function M.recordPractice(actor, ab, ret, silent)
    if not ret or not M.isPracticeTalent(ab) then return false end
    local s = M.ensure(actor)
    local total = (tonumber(s.practice.herbalism_uses) or 0) + 1
    local cycle = (tonumber(s.practice.herbalism_cycle) or 0) + 1
    s.practice.herbalism_uses = total
    s.practice.herbalism_cycle = cycle
    s.progress.herbalism = cycle
    if cycle >= M.PRACTICE_GOAL then
        s.practice.herbalism_cycle, s.progress.herbalism = 0, 0
        local ok, why = M.growNext(actor, "practice", silent)
        return true, ok and "grown" or why
    end
    return true, cycle
end

return M
