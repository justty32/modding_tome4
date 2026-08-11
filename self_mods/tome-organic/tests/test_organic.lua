local root = assert(arg[1], "addon root required")
ORGANIC_TEST_CATALOG = assert(loadfile(root .. "/data/catalog/herbalism.lua"))()
ORGANIC_TEST_TALENTS = { talents_def = {} }
for i, n in ipairs(ORGANIC_TEST_CATALOG) do
    local symbol, tid = "T_" .. n.short_name, 1000 + i
    ORGANIC_TEST_TALENTS[symbol] = tid
    ORGANIC_TEST_TALENTS.talents_def[tid] = n
end
local Organic = assert(loadfile(root .. "/data/lib/organic.lua"))()

local function actor()
    local a = { talents = {}, talents_types = {}, talents_types_mastery = {},
        __show_special_talents = { T_OG_HERB_REMOVED = true, T_SOMEONE_ELSE = true } }
    function a:learnTalentType(tt, v) self.talents_types[tt] = v end
    function a:getTalentTypeMastery(tt) return self.talents_types_mastery[tt] or 1 end
    function a:setTalentTypeMastery(tt, v) self.talents_types_mastery[tt] = v end
    function a:knowTalent(tid) return self.talents[tid] ~= nil end
    function a:learnTalent(tid) self.talents[tid] = (self.talents[tid] or 0) + 1 end
    return a
end

assert(Organic.validate())
local a = actor()
a.organic = { version = 0, nodes = { T_OG_HERB_GREEN_THUMB = "mentor", OG_HERB_GONE = "brew" } }
local s = assert(Organic.ensure(a))
assert(s.version == 1 and s.nodes == nil)
assert(s.grown.OG_HERB_GREEN_THUMB == "mentor" and not s.grown.OG_HERB_GONE)
assert(a.__show_special_talents.T_OG_HERB_REMOVED == nil)
assert(a.__show_special_talents.T_SOMEONE_ELSE == true)
assert(a.talents[Organic.tidFor("OG_HERB_GREEN_THUMB")] == 1)
assert(a.talents_types[Organic.TREE] == true)

local b = actor()
assert(Organic.ensure(b))
assert(not Organic.grow(b, "OG_HERB_BREWED_INSIGHT", "mentor"))
assert(Organic.grow(b, "OG_HERB_BREWED_INSIGHT", "brew"))
assert(b.organic.grown.OG_HERB_BREWED_INSIGHT == "brew")
assert(b.__show_special_talents[Organic.tidFor("OG_HERB_BREWED_INSIGHT")])
assert(not b.talents[Organic.tidFor("OG_HERB_BREWED_INSIGHT")])
assert(not Organic.grow(b, "OG_HERB_CLEANSING_POULTICE", "practice"))
assert(Organic.grow(b, "OG_HERB_CLEANSING_POULTICE", "mentor"))

local c = actor()
local ab = { mode = "activated", organic_practice = "herbalism", type = { "spell/test", 1 } }
assert(Organic.growNext(c, "mentor", true))
for _ = 1, 3 do assert(Organic.recordPractice(c, ab, true, true)) end
assert(Organic.growNext(c, "brew", true))
assert(Organic.growNext(c, "brew", true))
for _ = 1, 6 do assert(Organic.recordPractice(c, ab, true, true)) end
assert(Organic.growNext(c, "brew", true))
assert(Organic.growNext(c, "mentor", true))
for _ = 1, 3 do assert(Organic.recordPractice(c, ab, true, true)) end
local grown = 0
for _ in pairs(c.organic.grown) do grown = grown + 1 end
assert(grown == 9)
assert(c.organic.grown.OG_HERB_MASTER_APOTHECARY == "practice")
assert(c.talents[Organic.tidFor("OG_HERB_GREEN_THUMB")] == 1)
assert(c.talents[Organic.tidFor("OG_HERB_PATIENT_HANDS")] == 1)
assert(c.talents[Organic.tidFor("OG_HERB_TRAIL_SCENT")] == 1)
assert(c.talents[Organic.tidFor("OG_HERB_WARDING_INCENSE")] == 1)
assert(c.organic.practice.herbalism_uses == 12 and c.organic.practice.herbalism_cycle == 0)
local before = c.organic.practice.herbalism_uses
assert(not Organic.recordPractice(c, { mode = "passive" }, true, true))
assert(c.organic.practice.herbalism_uses == before)

print("[ORGANIC.TEST] OK")
