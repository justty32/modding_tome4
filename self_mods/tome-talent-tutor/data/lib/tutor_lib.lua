-- 技藝導師對話輔助函式。
-- 收集技能樹、判斷傳授狀態、提供 UI 輔助字串與分頁 ID。
-- 由 chats/tutor.lua 載入，不應直接引用。

local ActorTalents = require "engine.interface.ActorTalents"

local M = {}

M.PER_PAGE = 10
local SKIP_CAT = { base = true, inscriptions = true }

M.CAT_NAME = {
    technique = "戰技", cunning = "靈巧", spell = "法術", celestial = "星辰",
    chronomancy = "時空", corruption = "腐化", cursed = "詛咒", psionic = "靈能",
    ["wild-gift"] = "自然", undead = "不死", golem = "傀儡", race = "種族",
    uber = "傳奇", steamtech = "蒸汽科技", other = "其他", misc = "雜項",
}
M.CAT_ORDER = {
    "technique", "cunning", "spell", "celestial", "chronomancy",
    "corruption", "cursed", "psionic", "wild-gift",
    "golem", "undead", "race", "uber", "steamtech", "other", "misc",
}

--- 遍歷所有技能樹，依大類分組並排序，回傳 by_cat table。
-- talents_types_def 同時有陣列部分與字串鍵（ActorTalents.lua:59-60），
-- 所以濾掉數字鍵，否則每棵樹會出現兩次。
function M.buildByCat()
    local by_cat = {}
    for tt, def in pairs(ActorTalents.talents_types_def) do
        if type(tt) == "string" then
            local cat = tt:match("^([^/]+)/")
            if cat and not SKIP_CAT[cat] then
                by_cat[cat] = by_cat[cat] or {}
                table.insert(by_cat[cat], { id = tt, name = def.name or tt, generic = def.generic })
            end
        end
    end
    for _, list in pairs(by_cat) do
        table.sort(list, function(a, b) return a.name < b.name end)
    end
    return by_cat
end

--- 玩家對某棵樹的三種狀態（ActorTalents.lua:889-891）：
---   nil   = 沒聽過
---   false = 已顯現，但要花類別點才能加點
---   true  = 已解鎖
function M.known_state(player, tt) return player:knowTalentType(tt) end

--- 將一棵樹傳授給玩家。
-- learnTalentType 的短路條件是 `if self.talents_types[tt] then return end`
-- （ActorTalents.lua:989），**只有 true 會擋**；false 是 falsy，
-- 所以 false → true 其實它自己就能做到。這裡分開寫只是把三種狀態講明白。
-- 不會幫忙補熟練度，那要自己設。
function M.grant(player, tt)
    if M.known_state(player, tt) == nil then
        player:learnTalentType(tt, true)
    else
        player.talents_types[tt] = true
    end
    if player:getTalentTypeMastery(tt) < 1 then
        player:setTalentTypeMastery(tt, 1.0)
    end
    player.changed = true
end

--- 回傳 true 表示這棵樹還可以傳授（尚未學會）。
function M.grantable(player, tt) return M.known_state(player, tt) ~= true end

--- 對話選項的標籤文字（靜態字串，Chat.lua:101 直接取 a[1]）。
-- 已學會的樹靠 cond 濾掉，不靠標籤標示。
function M.tree_label(e)
    local tag = e.generic and " #GREY#(通用)#LAST#" or ""
    return ("學習 #LIGHT_BLUE#%s#LAST#%s"):format(e.name, tag)
end

--- 生成每個大類分頁用的對話 id。
function M.cat_chat_id(cat, page) return ("cat_%s_%d"):format(cat, page) end

-- ---------------------------------------------------------------------------
-- 遺忘
-- ---------------------------------------------------------------------------

local CAT_ORDER_INDEX = {}
for i, c in ipairs(M.CAT_ORDER) do CAT_ORDER_INDEX[c] = i end

--- 回傳 true 表示玩家「有」這棵樹（true 或 false 皆算，見 LevelupDialog.lua:506
--- 的 `not (talents_types[tt] == nil)`），且不是 base / inscriptions 這種內部樹。
function M.forgettable(player, tt)
    local cat = tt:match("^([^/]+)/")
    if cat and SKIP_CAT[cat] then return false end
    return player.talents_types[tt] ~= nil
end

--- 玩家目前已學、且屬於 tt 這棵樹的天賦清單（未拆點前的快照）。
-- 只走 player.talents（已學的），用 getTalentFromId 取定義比對 t.type[1]。
-- 先蒐集成 list 再回傳，呼叫端才能安全地邊迭代結果邊拆點
-- （不能邊迭代 player.talents 邊改它，那是活的表）。
function M.tree_talents(player, tt)
    local list = {}
    for id in pairs(player.talents) do
        local t = player:getTalentFromId(id)
        if t and t.type[1] == tt then
            list[#list + 1] = { id = id, raw = player:getTalentLevelRaw(id), generic = t.generic }
        end
    end
    return list
end

--- 玩家目前可遺忘的樹清單：{ id, name, generic, cat, n_talents, n_points }。
-- 只走 player.talents_types（玩家有的樹），排序先照 CAT_ORDER 再照名字，
-- 跟 buildByCat() 用同一套排序邏輯，UI 感覺才會一致。
function M.known_trees(player)
    local list = {}
    for tt in pairs(player.talents_types) do
        if type(tt) == "string" and M.forgettable(player, tt) and ActorTalents.talents_types_def[tt] then
            local def = ActorTalents.talents_types_def[tt]
            local talents = M.tree_talents(player, tt)
            local n_points = 0
            for _, t in ipairs(talents) do n_points = n_points + t.raw end
            list[#list + 1] = {
                id = tt, name = def.name or tt, generic = def.generic,
                cat = tt:match("^([^/]+)/") or tt,
                n_talents = #talents, n_points = n_points,
            }
        end
    end
    table.sort(list, function(a, b)
        local oa, ob = CAT_ORDER_INDEX[a.cat] or math.huge, CAT_ORDER_INDEX[b.cat] or math.huge
        if oa ~= ob then return oa < ob end
        return a.name < b.name
    end)
    return list
end

--- 徹底遺忘一棵樹：一點一點拆掉樹裡所有已學天賦、清掉樹狀態本身、
--- 視 refund 決定要不要退還天賦點，最後夾回資源現值。
--
-- 拆點一定要一次一點（unlearnTalent(id, 1)），不能一次傳 nb=raw：
-- ToME 覆寫版 unlearnTalent（mod/class/Actor.lua:5284）的善後——關持續技（:5316）、
-- 資源池最後一參照退回時連帶 unlearn（:5307-5313）、清 __talent_source buff（:5319-5323）、
-- recomputeRegenResources——是掛在**每次呼叫**的尾巴，一點一點拆才是原版升級畫面
-- （LevelupDialog.lua:415-421）走的同一條路。engine 版 unlearnTalentType
-- （engine/interface/ActorTalents.lua:1001）只會把值設成 false（看得到沒解鎖），
-- 我們要的是徹底消失，所以樹本身直接寫 nil，不呼叫它。
--
-- @return n_talents, refund_class, refund_generic
function M.forget(player, tt, refund)
    local list = M.tree_talents(player, tt)
    local n_talents = #list
    local refund_class, refund_generic = 0, 0
    local failed = {}

    for _, entry in ipairs(list) do
        local guard = entry.raw + 5 -- 安全計數器：防 unlearnTalent 回 false 時的無限迴圈
        while player:knowTalent(entry.id) and guard > 0 do
            guard = guard - 1
            local ok, unlearnt = pcall(player.unlearnTalent, player, entry.id, 1)
            if not ok then
                failed[#failed + 1] = entry.id
                break
            end
            if unlearnt then
                if entry.generic then refund_generic = refund_generic + 1 else refund_class = refund_class + 1 end
            end
        end
    end

    -- 清掉樹本身：nil 而非 false，理由見上方函式註解。
    player.talents_types[tt] = nil
    if player.talents_types_mastery then player.talents_types_mastery[tt] = nil end
    if player.__increased_talent_types then player.__increased_talent_types[tt] = nil end
    if player.__hidden_talent_types then player.__hidden_talent_types[tt] = nil end

    if refund then
        player.unused_talents = (player.unused_talents or 0) + refund_class
        player.unused_generics = (player.unused_generics or 0) + refund_generic
        -- 類別點（unused_talents_types）一律不退：這 addon 本來就免費送樹，退了會無限增生。
    end

    -- 保險夾值：被遺忘的被動可能提供過 max_mana / max_life 之類的暫時值，
    -- 拆完現值可能超過新的上限。incFunction 官方寫法見 ActorResource.lua:75-77，
    -- 內部就是 util.bound；resources_def 陣列部分＋短名鍵兩用（同檔 :63-65），
    -- 用 ipairs 只走陣列部分，不會重複夾。
    if player.life > player.max_life then player.life = player.max_life end
    for _, rd in ipairs(player.resources_def or {}) do
        if rd.incFunction and player[rd.incFunction] then player[rd.incFunction](player, 0) end
    end
    player:recomputeRegenResources()
    player.changed = true

    if #failed > 0 then
        game.logPlayer(player, "#RED#有 %d 個天賦拆除時發生錯誤，已略過：%s#LAST#",
            #failed, table.concat(failed, ", "))
    end

    return n_talents, refund_class, refund_generic
end

--- 遺忘分頁對話的標籤文字。刻意跟 tree_label 分開寫，不動舊的。
function M.forget_label(e)
    local tag = e.generic and "(通用) " or "(職業) "
    return ("忘記 #LIGHT_BLUE#%s#LAST# #GREY#%s(%d 個天賦/%d 點)#LAST#"):
        format(e.name, tag, e.n_talents, e.n_points)
end

--- 生成遺忘清單分頁用的對話 id。
function M.forget_chat_id(page) return ("forget_%d"):format(page) end

--- 生成單棵樹確認對話的 id。tt 裡的 "/" 換成 "_" 只是好認，table key 本身不必改。
function M.forget_confirm_id(tt) return ("forget_confirm_%s"):format((tt:gsub("/", "_"))) end

return M
