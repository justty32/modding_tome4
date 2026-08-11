-- P0 產物：不依 DLC 的可飲用藥劑。由 hooks/load.lua append 到原版 potion 清單。
local function drink(name, fun)
    return { name=name, use_simple={name="飲用", use=function(self, who, inven, item)
        fun(who)
        return {used=true, id=true, destroy=true}
    end} }
end

local function heal(n) return function(who) who:heal(n, who) end end
local function mana(n) return function(who) who:incMana(n) end end
local function stamina(n) return function(who) who:incStamina(n) end end

local defs = {
    { "CR_BREW_RESTORATIVE", "restorative draught", heal(35) },
    { "CR_BREW_CLARITY", "clarity tonic", mana(35) },
    { "CR_BREW_VIGOR", "vigour cordial", stamina(35) },
    { "CR_BREW_BALM", "soothing balm", heal(60) },
    { "CR_BREW_EMBER", "ember cordial", stamina(65) },
    { "CR_BREW_AMBROSIA", "amber ambrosia", mana(70) },
}

for _, d in ipairs(defs) do
    local e = drink(d[2], d[3])
    e.base = "BASE_POTION"
    e.define_as = d[1]
    e.level_range = {1, 50}
    e.rarity = 0
    e.cost = 8
    e.identified = true
    e.not_in_stores = true
    newEntity(e)
end

local function schematic(id, name)
    newEntity{ base="BASE_POTION", define_as="CR_SCHEMATIC_"..id,
        name="schematic: "..name, level_range={1, 50}, rarity=0, cost=15,
        identified=true, not_in_stores=true,
        use_simple={name="研讀圖紙", use=function(self, who, inven, item)
            if _G.__crafting_brewing.learn(game.party, id) then return {used=true, id=true, destroy=true} end
            game.logPlayer(who, "#LIGHT_BLUE#這張圖紙記載的配方你早已學會。")
            return {used=true, id=true, destroy=false}
        end},
    }
end
schematic("BALM", "安撫香膏")
schematic("EMBER", "餘燼甘露")
schematic("AMBROSIA", "琥珀仙釀")
