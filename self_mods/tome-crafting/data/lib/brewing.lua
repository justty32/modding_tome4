-- 釀造 P0：小型、資料驅動的配方層；狀態儲存在 game.party，與一般天賦點隔離。
local M = {}

M.recipes = {
    RESTORATIVE = {name="復原藥劑", out="CR_BREW_RESTORATIVE", mats={CR_HERB=2, CR_HONEY=1}, starter=true},
    CLARITY = {name="清明藥劑", out="CR_BREW_CLARITY", mats={CR_MOSS=2, CR_HONEY=1}, starter=true},
    VIGOR = {name="活力藥劑", out="CR_BREW_VIGOR", mats={CR_HERB=1, CR_ASH=1, CR_HONEY=1}, starter=true},
    BALM = {name="安撫香膏", out="CR_BREW_BALM", mats={CR_HERB=3, CR_MOSS=1, CR_ESSENCE=1}, crafts=3},
    EMBER = {name="餘燼甘露", out="CR_BREW_EMBER", mats={CR_ASH=3, CR_HONEY=1, CR_ESSENCE=1}, crafts=7},
    AMBROSIA = {name="琥珀仙釀", out="CR_BREW_AMBROSIA", mats={CR_HERB=2, CR_MOSS=2, CR_HONEY=2, CR_ESSENCE=2}, crafts=12},
}
M.order = {"RESTORATIVE", "CLARITY", "VIGOR", "BALM", "EMBER", "AMBROSIA"}
M.material_names = {
    CR_HERB="野生藥草", CR_MOSS="月苔", CR_HONEY="琥珀蜜",
    CR_ASH="餘燼灰", CR_ESSENCE="蒸餾精華",
}

function M.materialName(id) return M.material_names[id] or id end

function M.ensure(party)
    if type(party.crafting_brewing) ~= "table" then party.crafting_brewing = {} end
    party.crafting_brewing.known = type(party.crafting_brewing.known) == "table" and party.crafting_brewing.known or {}
    party.crafting_brewing.crafts = tonumber(party.crafting_brewing.crafts) or 0
    local s = party.crafting_brewing
    for id in pairs(s.known) do if not M.recipes[id] then s.known[id] = nil end end
    if not s.starter then
        s.starter = true
        for id, r in pairs(M.recipes) do if r.starter then s.known[id] = true end end
        for _, id in ipairs({"CR_HERB", "CR_MOSS", "CR_HONEY", "CR_ASH"}) do party:collectIngredient(id, 4, true) end
    end
    return s
end

function M.learnProgress(party, s)
    for id, r in pairs(M.recipes) do
        if r.crafts and s.crafts >= r.crafts and not s.known[id] then
            s.known[id] = true
            game.log("#LIGHT_GREEN#釀造練習使你領悟了配方：%s。", r.name)
        end
    end
end

function M.learn(party, id)
    local s, r = M.ensure(party), M.recipes[id]
    if not r or s.known[id] then return false end
    s.known[id] = true
    game.log("#LIGHT_GREEN#你學會了釀造配方：%s。", r.name)
    return true
end

function M.describe(id, party)
    local r, s = M.recipes[id], M.ensure(party)
    if not r then return "未知配方" end
    local a = {}; for mat, nb in pairs(r.mats) do a[#a+1] = M.materialName(mat).." x"..nb end
    return r.name..(s.known[id] and "（已學）" or "（尚未領悟）").."："..table.concat(a, "、")
end

function M.canCraft(party, id)
    local r, s = M.recipes[id], M.ensure(party)
    if not (r and s.known[id]) then return false end
    for mat, nb in pairs(r.mats) do if not party:hasIngredient(mat, nb) then return false end end
    return true
end

function M.giveSchematic(actor)
    local party = game.party
    for _, id in ipairs(M.order) do
        local r = M.recipes[id]
        if r.crafts and not M.ensure(party).known[id] then
            local out = game.zone:makeEntityByName(game.level, "object", "CR_SCHEMATIC_"..id, true)
            local inv = actor:getInven("INVEN")
            if out then out:identify(true) end
            if out and inv and actor:addObject(inv, out) then
                game.logPlayer(actor, "#LIGHT_GREEN#工坊教官交給你一張%s的圖紙。", r.name)
                return true
            end
            game.logPlayer(actor, "#LIGHT_RED#背包沒有空位，無法取得圖紙。")
            return nil
        end
    end
    game.logPlayer(actor, "#LIGHT_BLUE#你已掌握所有目前的進階釀造配方。")
end

function M.craft(actor, id)
    local party, r = game.party, M.recipes[id]
    if not (party and r) then return nil end
    local s = M.ensure(party)
    if not s.known[id] then
        game.logPlayer(actor, "#LIGHT_RED#尚未學會%s；持續釀造可領悟新配方。", r.name)
        return nil
    end
    for mat, nb in pairs(r.mats) do
        if not party:hasIngredient(mat, nb) then
            game.logPlayer(actor, "#LIGHT_RED#材料不足：%s。", M.describe(id, party))
            return nil
        end
    end
    local out = game.zone and game.zone:makeEntityByName(game.level, "object", r.out, true)
    local inv = actor:getInven("INVEN")
    if out then out:identify(true) end
    if not out or not inv then
        game.logPlayer(actor, "#LIGHT_RED#釀造失敗：無法建立成品；材料未扣除。")
        return nil
    end
    local before = {}
    for mat, nb in pairs(r.mats) do
        before[mat] = party.ingredients[mat] or 0
        if not party:useIngredient(mat, nb) then
            for old, count in pairs(before) do party.ingredients[old] = count end
            game.logPlayer(actor, "#LIGHT_RED#釀造失敗：材料狀態已改變；材料已回復。")
            return nil
        end
    end
    if not actor:addObject(inv, out, true) then
        for mat, count in pairs(before) do party.ingredients[mat] = count end
        game.logPlayer(actor, "#LIGHT_RED#釀造失敗：背包沒有空位；材料已回復。")
        return nil
    end
    s.crafts = s.crafts + 1
    game.logPlayer(actor, "#LIGHT_GREEN#你釀出了%s。", r.name)
    M.learnProgress(party, s)
    return out
end

function M.forage(actor)
    local party, s = game.party, M.ensure(game.party)
    local ids = {"CR_HERB", "CR_MOSS", "CR_HONEY", "CR_ASH"}
    local id = ids[rng.range(1, #ids)]
    party:collectIngredient(id, 1, true)
    game.logPlayer(actor, "#LIGHT_GREEN#你採得了一份釀造材料（%s）。", M.materialName(id))
    return true
end

function M.distill(actor)
    local party = game.party
    local def = party and party:getIngredient("CR_ESSENCE")
    local have = party and party.ingredients["CR_ESSENCE"] or 0
    if not def or (def.max ~= -1 and have >= def.max) then
        game.logPlayer(actor, "#LIGHT_RED#蒸餾精華的材料庫已滿。")
        return nil
    end
    local inv = actor:getInven("INVEN")
    for i, o in ipairs(inv or {}) do if o.type == "gem" then
        local name = o:getName{no_count=true}
        local removed = actor:removeObject(inv, i)
        if not removed then return nil end
        party:collectIngredient("CR_ESSENCE", 1, true)
        game.logPlayer(actor, "#LIGHT_GREEN#你把%s蒸餾成了魔法精華。", name)
        return true
    end end
    game.logPlayer(actor, "#LIGHT_RED#蒸餾需要一顆背包中的寶石。")
end

function M.selfcheck()
    local n = 0; for id, r in pairs(M.recipes) do if id and r.out and r.mats then n = n + 1 end end
    return n == 6, n
end

return M
