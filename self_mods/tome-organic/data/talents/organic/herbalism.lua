local Organic = dofile("/data-organic/lib/organic.lua")
local catalog = Organic.catalog()

newTalentType {
    type = Organic.TREE,
    name = "organic / herbalism",
    description = "Knowledge that grows through brewing, mentoring, and deliberate practice.",
    generic = true,
}

for _, node in ipairs(catalog) do
    local entry = node
    local t = {}
    for k, v in pairs(entry) do t[k] = v end
    t.type = { Organic.TREE, entry.tier }
    t.hide = true
    t.no_unlearn_last = entry.grow.cost == "free"
    t.require = {
        special = {
            desc = entry.grow.hint,
            fct = function(actor) return Organic.isGrown(actor, entry.short_name) end,
        },
    }
    newTalent(t)
end
