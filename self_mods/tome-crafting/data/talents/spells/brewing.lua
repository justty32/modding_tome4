-- 釀造介面。每個配方都是免費給予的按鈕；是否已學由 party 的配方冊判定。
local function lib() return _G.__crafting_brewing end

newTalentType{
    type="spell/brewing", name="釀造", description="獨立於一般天賦點的藥劑製作。",
    generic=false, allow_random=false,
}

newTalent{
    name="釀造冊", short_name="CR_BREWING_BOOK", type={"spell/brewing", 1}, points=1,
    mode="activated", no_energy=true, no_npc_use=true, no_unlearn_last=true,
    action=function(self, t)
        if not (lib() and game and game.party) then return nil end
        game:registerDialog(require("mod.dialogs.BrewingDialog").new(self))
        return true
    end,
    info=function() return "打開可操作的配方列表；列出已學狀態、材料庫與可製作狀態。釀造不消耗一般天賦點。" end,
}

newTalent{
    name="採集藥材", short_name="CR_BREW_FORAGE", type={"spell/brewing", 2}, points=1,
    mode="activated", cooldown=20, no_npc_use=true, no_unlearn_last=true,
    action=function(self, t) return lib() and lib().forage(self) end,
    info=function() return "在周遭採集一份可放入材料銀行的釀造材料。冷卻：20 回合。" end,
}

newTalent{
    name="蒸餾寶石", short_name="CR_BREW_DISTILL", type={"spell/brewing", 3}, points=1,
    mode="activated", no_energy=true, no_npc_use=true, no_unlearn_last=true,
    action=function(self, t) return lib() and lib().distill(self) end,
    info=function() return "消耗背包中一顆寶石，換成一份蒸餾精華；精華可解鎖高階配方的製作。" end,
}

local order = {"RESTORATIVE", "CLARITY", "VIGOR", "BALM", "EMBER", "AMBROSIA"}
for i, id in ipairs(order) do
    local recipe = id
    newTalent{
        name="釀造："..({RESTORATIVE="復原藥劑", CLARITY="清明藥劑", VIGOR="活力藥劑", BALM="安撫香膏", EMBER="餘燼甘露", AMBROSIA="琥珀仙釀"})[id],
        short_name="CR_BREW_"..id, type={"spell/brewing", i + 3}, points=1,
        mode="activated", no_energy=true, no_npc_use=true, no_unlearn_last=true,
        action=function(self, t) return lib() and lib().craft(self, recipe) ~= nil end,
        info=function(self)
            local b = lib(); return b and game and game.party and b.describe(recipe, game.party) or "釀造資料尚未載入。"
        end,
    }
end
