local function passive(field, low, high)
    return function(self, t, p)
        self:talentTemporaryValue(p, field, self:combatTalentScale(t, low, high))
    end
end

return {
    {
        short_name = "OG_HERB_BREWED_INSIGHT", name = "Brewed Insight", tier = 1,
        grow = { sources = { "brew" }, seeds = {}, cost = "point", visibility = "guide",
            hint = "Drink a draught of field insight." },
        points = 5, mode = "activated", cooldown = 12, no_energy = true,
        organic_practice = "herbalism",
        getHeal = function(self, t) return self:combatTalentScale(t, 30, 130) end,
        action = function(self, t) self:heal(t.getHeal(self, t), t); return true end,
        info = function(self, t) return ("Apply a memorised field salve, healing %d life."):format(t.getHeal(self, t)) end,
    },
    {
        short_name = "OG_HERB_GREEN_THUMB", name = "Green Thumb", tier = 1,
        grow = { sources = { "mentor" }, seeds = {}, cost = "free", visibility = "guide",
            hint = "Consult the herbal mentor from the Escape menu." },
        points = 1, mode = "passive", passives = passive("life_regen", 1.5, 1.5),
        info = function() return "Patient plant lore grants 1.5 life regeneration." end,
    },
    {
        short_name = "OG_HERB_PATIENT_HANDS", name = "Patient Hands", tier = 1,
        grow = { sources = { "practice" }, seeds = {}, cost = "free", visibility = "guide",
            hint = "Successfully use three herbal, healing, or nature talents." },
        points = 1, mode = "passive", passives = passive("healing_factor", 0.05, 0.05),
        info = function() return "Practice improves all healing received by 5%." end,
    },
    {
        short_name = "OG_HERB_CLEANSING_POULTICE", name = "Cleansing Poultice", tier = 2,
        grow = { sources = { "brew", "mentor" }, seeds = { "OG_HERB_BREWED_INSIGHT" },
            cost = "point", visibility = "mystery", hint = "Study cleansing plants after Brewed Insight." },
        points = 5, mode = "activated", cooldown = 16, no_energy = true,
        organic_practice = "herbalism",
        action = function(self, t)
            local n = self:removeEffectsFilter(self, { status = "detrimental", subtype = { poison = true, disease = true } }, 1)
            if n == 0 then game.logPlayer(self, "The poultice finds no poison or disease to draw out.") end
            return true
        end,
        info = function() return "Remove one detrimental poison or disease." end,
    },
    {
        short_name = "OG_HERB_TRAIL_SCENT", name = "Trail Scent", tier = 2,
        grow = { sources = { "practice" }, seeds = { "OG_HERB_GREEN_THUMB" },
            cost = "free", visibility = "mystery", hint = "Practise after learning Green Thumb." },
        points = 1, mode = "passive", passives = passive("pin_immune", 0.10, 0.10),
        info = function() return "Reading crushed leaves grants 10% pin immunity." end,
    },
    {
        short_name = "OG_HERB_STEADY_INFUSION", name = "Steady Infusion", tier = 2,
        grow = { sources = { "mentor", "practice" }, seeds = { "OG_HERB_PATIENT_HANDS" },
            cost = "point", visibility = "mystery", hint = "Deepen Patient Hands through teaching or practice." },
        points = 5, mode = "passive", passives = passive("max_life", 15, 75),
        info = function(self, t) return ("Careful tonics increase maximum life by %d."):format(self:combatTalentScale(t, 15, 75)) end,
    },
    {
        short_name = "OG_HERB_RENEWING_DRAUGHT", name = "Renewing Draught", tier = 3,
        grow = { sources = { "brew" }, seeds = { "OG_HERB_BREWED_INSIGHT", "OG_HERB_PATIENT_HANDS" },
            cost = "point", visibility = "mystery", hint = "Combine Brewed Insight with Patient Hands." },
        points = 5, mode = "activated", cooldown = 20, no_energy = true,
        organic_practice = "herbalism",
        getHeal = function(self, t) return self:combatTalentScale(t, 70, 260) end,
        action = function(self, t) self:heal(t.getHeal(self, t), t); return true end,
        info = function(self, t) return ("Drink a concentrated draught, healing %d life."):format(t.getHeal(self, t)) end,
    },
    {
        short_name = "OG_HERB_WARDING_INCENSE", name = "Warding Incense", tier = 3,
        grow = { sources = { "mentor" }, seeds = { "OG_HERB_GREEN_THUMB", "OG_HERB_CLEANSING_POULTICE" },
            cost = "free", visibility = "mystery", hint = "Ask a mentor about warding smoke after mastering cleansing." },
        points = 1, mode = "passive",
        passives = function(self, t, p)
            self:talentTemporaryValue(p, "combat_physresist", 4)
            self:talentTemporaryValue(p, "combat_mentalresist", 4)
            self:talentTemporaryValue(p, "combat_spellresist", 4)
        end,
        info = function() return "Protective smoke grants 4 to all saves." end,
    },
    {
        short_name = "OG_HERB_MASTER_APOTHECARY", name = "Master Apothecary", tier = 4,
        grow = { sources = { "brew", "mentor", "practice" },
            seeds = { "OG_HERB_STEADY_INFUSION", "OG_HERB_RENEWING_DRAUGHT", "OG_HERB_WARDING_INCENSE" },
            cost = "point", visibility = "mystery", hint = "Unite the three advanced herbal disciplines." },
        points = 5, mode = "passive", passives = passive("healing_factor", 0.04, 0.20),
        info = function(self, t) return ("Mastery improves all healing received by %d%%."):format(self:combatTalentScale(t, 4, 20)) end,
    },
}
