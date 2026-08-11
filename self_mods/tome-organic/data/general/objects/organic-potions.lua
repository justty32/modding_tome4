local Organic = dofile("/data-organic/lib/organic.lua")

newEntity {
    base = "BASE_POTION",
    define_as = "ORGANIC_FIELD_INSIGHT_DRAUGHT",
    name = "draught of field insight",
    unided_name = "green-flecked potion",
    identified = true,
    level_range = { 1, 50 }, rarity = 12, cost = 18,
    color = colors.LIGHT_GREEN,
    desc = [[A bitter practical lesson suspended in a single swallow. Each draught grows the next ready brewing insight.]],
    use_simple = {
        name = "drink the field insight",
        use = function(self, who)
            local ok, why = Organic.growNext(who, "brew")
            if not ok then
                game.logPlayer(who, "The draught teaches you nothing new (%s).", why)
                return { used = false }
            end
            return { used = true, id = true, destroy = true }
        end,
    },
}
