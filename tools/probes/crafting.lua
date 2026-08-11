-- Crafting and brewing state: recipes, materials, and learned progress.
local b = rawget(_G, "__crafting_brewing")
local party = game and game.party
if not (b and party) then print("[CRAFTING.PROBE] loaded=false") return end
local s = b.ensure(party)
local known, craftable, recipes = 0, 0, 0
for _, id in ipairs(b.order or {}) do
    recipes = recipes + 1
    if s.known[id] then known = known + 1 end
    if b.canCraft(party, id) then craftable = craftable + 1 end
end
local mats = {}
for _, id in ipairs({"CR_HERB", "CR_MOSS", "CR_HONEY", "CR_ASH", "CR_ESSENCE"}) do
    mats[#mats + 1] = id .. ":" .. tostring((party.ingredients or {})[id] or 0)
end
print("[CRAFTING.PROBE] loaded=true recipes=" .. recipes .. " known=" .. known ..
    " craftable=" .. craftable .. " crafts=" .. tostring(s.crafts or 0) .. " mats=" .. table.concat(mats, ","))
