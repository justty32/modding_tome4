-- 攔截天賦使用，讓「觸發任何銘文」都累積符文充能。
--
-- 為什麼是 postUseTalent 而不是 usedInscription：
--   mod/class/interface/ActorInscriptions.lua:149 的 usedInscription() 在整個模組裡
--   **沒有任何呼叫者**（grep 全庫只有定義本身），它是死代碼。
--   真正可靠的識別方式是天賦上的 is_inscription 旗標
--   （data/talents/misc/inscriptions.lua:60 由 newInscription 統一加上）。
--   而 ToME 沒有提供 "Actor:postUseTalent" 這個 hook（Actor.lua 只有 preUseTalent 的 hook，
--   見 mod/class/Actor.lua:5946），所以只能 superload。

local _M = loadPrevious(...)

local base_postUseTalent = _M.postUseTalent

--- 取得共鳴判定庫（純函數模組，由 hooks/load.lua 掛上全域）
function _M:runewrightResonanceLib()
    return _G.__runewright_resonance
end

--- 目前身上的銘文清單，轉成共鳴庫吃的格式。
--- id 用 t.short_name（英文、與語系無關）；t.name 已被 _t 翻譯過，只能拿來顯示。
function _M:runewrightInscriptionList()
    local list = {}
    if not self.inscriptions then return list end
    for i = 1, (self.max_inscriptions or 3) do
        local name = self.inscriptions[i]
        if name then
            local t = self:getTalentFromId(self["T_" .. name])
            if t then
                local kind = (t.type and t.type[1] or ""):gsub("^inscriptions/", "")
                list[#list + 1] = { id = t.short_name, name = t.name, kind = kind }
            end
        end
    end
    return list
end

--- 目前啟動中的共鳴。學會「共鳴之心」才有效。
function _M:runewrightResonances()
    local lib = self:runewrightResonanceLib()
    if not lib then return {} end
    if not self:knowTalent(self.T_RW_RESONANT_MIND) then return {} end
    return lib.evaluate(self:runewrightInscriptionList())
end

--- ᛗ Mannaz（曼納茲・人之符）的加成隨「啟動中的共鳴數量」浮動，
--- 所以不能寫在天賦的 passives（那只在學習時計算一次）。
--- 每次共鳴集合變動時，撤掉舊的 temporary value 再上新的。
function _M:runewrightApplyMannaz(active_count)
    if self.__rw_mannaz_tv then
        self:removeTemporaryValue("combat_spellpower", self.__rw_mannaz_tv)
        self.__rw_mannaz_tv = nil
    end
    if not self:knowTalent(self.T_RW_MANNAZ) then return end
    local t = self:getTalentFromId(self.T_RW_MANNAZ)
    local bonus = active_count * t.getPowerPerResonance(self, t)
    if bonus > 0 then
        self.__rw_mannaz_tv = self:addTemporaryValue("combat_spellpower", bonus)
    end
end

--- 套用共鳴的宣告式效果。
--- 效果資料放在 data/lib/resonance.lua 的 def.effects（純資料），
--- 這裡只負責泛用地 addTemporaryValue / removeTemporaryValue。
function _M:runewrightApplyResonanceEffects(active)
    -- 先撤掉上一輪的全部加成
    if self.__rw_resonance_tvs then
        for _, tv in ipairs(self.__rw_resonance_tvs) do
            self:removeTemporaryValue(tv[1], tv[2])
        end
    end
    self.__rw_resonance_tvs = {}

    for _, def in ipairs(active) do
        for attr, val in pairs(def.effects or {}) do
            -- addTemporaryValue 對表值（resists / inc_damage）與純量都適用
            local id = self:addTemporaryValue(attr, val)
            table.insert(self.__rw_resonance_tvs, { attr, id })
        end
    end
end

--- 共鳴集合變動時：套用效果、Mannaz 加成，並通知玩家。
--- 由 RW_RESONANT_MIND 的 callbackOnActBase 每回合呼叫（Actor.lua:646 fireTalentCheck），
--- 以及 postUseTalent 觸發銘文時呼叫。集合沒變就直接返回，避免每回合重建 temporary value。
function _M:runewrightSyncResonances()
    local active = self:runewrightResonances()
    local now = {}
    for _, d in ipairs(active) do now[d.id] = true end

    local prev = self.__runewright_active_resonances or {}
    local changed = false
    for id in pairs(now) do if not prev[id] then changed = true end end
    for id in pairs(prev) do if not now[id] then changed = true end end
    if not changed and self.__rw_resonance_tvs then return end

    for _, d in ipairs(active) do
        if not prev[d.id] then
            game.logPlayer(self, "#YELLOW#共鳴啟動：%s#LAST# %s", d.name, d.desc)
        end
    end
    for id in pairs(prev) do
        if not now[id] then game.logPlayer(self, "#GREY#一道共鳴消失了。#LAST#") break end
    end

    self.__runewright_active_resonances = now
    self:runewrightApplyResonanceEffects(active)
    self:runewrightApplyMannaz(#active)
end

-- ---------------------------------------------------------------------------
-- 薩滿（Shaman）共用 API
--
-- ⚠️ 為什麼這些要掛在 Actor 上，而不是像原版一樣當 global：
--   engine/interface/ActorTalents.lua:31-45 的 loadDefinition **每次呼叫都建一個新 env**
--   （`__index` 指向 getfenv(2)）。原版 data/talents/gifts/gifts.lua:121 的 setupSummon
--   是宣告在「原版那一串 load() 共用的那個 env」裡的 global，**不在 _G**，
--   所以我們用 ActorTalents:loadDefinition() 另外載入的天賦檔**看不到它**。
--   實裝過的第三方 addon verdant 的解法是自己再複製一份
--   （vendor/orig/verdant/data/talents/talents.lua:32、alter-gifts.lua:184）。
--   掛在 Actor 上比複製乾淨：天賦檔一律用 self:shamanXxx()，永遠拿得到。
-- ---------------------------------------------------------------------------

--- 已學會的精魂天賦「種類數」。
--- 精魂天賦靠 t.is_spirit 旗標識別（每個精魂天賦定義時自己帶）。
function _M:shamanSpiritTypes()
    local n = 0
    for tid, lev in pairs(self.talents) do
        if (lev or 0) > 0 then
            local t = self:getTalentFromId(tid)
            if t and t.is_spirit then n = n + 1 end
        end
    end
    return n
end

--- 已學會的精魂天賦等級總和。
function _M:shamanSpiritLevels()
    local n = 0
    for tid, lev in pairs(self.talents) do
        local t = self:getTalentFromId(tid)
        if t and t.is_spirit then n = n + (self:getTalentLevelRaw(tid) or 0) end
    end
    return n
end

--- 依 spirit_element 過濾的種類數（"sky"/"sea"/"forest"/"waste"/"desert"）。
function _M:shamanSpiritTypesOf(element)
    local n = 0
    for tid, lev in pairs(self.talents) do
        if (lev or 0) > 0 then
            local t = self:getTalentFromId(tid)
            if t and t.is_spirit and t.spirit_element == element then n = n + 1 end
        end
    end
    return n
end

--- 場上屬於自己的圖騰清單。
--- 圖騰用 is_shaman_totem 旗標識別，並帶 wild_gift_summon_ignore_cap
--- （gifts.lua:98 的召喚計數會跳過它，所以圖騰不佔召喚上限）。
function _M:shamanTotems()
    local list = {}
    if not game.level then return list end
    for _, e in pairs(game.level.entities or {}) do
        if e.is_shaman_totem and e.summoner == self and not e.dead then list[#list + 1] = e end
    end
    return list
end

--- 圖騰上限。設計暫定 3 根；shaman_totem_max 屬性可再加。
function _M:shamanTotemMax()
    return 3 + (self:attr("shaman_totem_max") or 0)
end

--- 還能不能再插一根圖騰。回傳 true 表示可以。
function _M:shamanCanPlaceTotem(silent)
    local nb, max = #self:shamanTotems(), self:shamanTotemMax()
    if nb >= max then
        if not silent then
            game.logPlayer(self, "#PINK#你最多只能同時維持 %d 根圖騰。#LAST#", max)
        end
        return false
    end
    return true
end

--- 建立召喚物。這是原版 setupSummon（gifts.lua:121-188）的移植版，
--- 差別只在它是 method、而且 no_control 參數真的有作用
--- （原版那行 `control=can_control and ...` 的 can_control 是未定義的 global，恆為 nil）。
function _M:shamanSetupSummon(m, x, y, no_control)
    m.unused_stats = 0
    m.unused_talents = 0
    m.unused_generics = 0
    m.unused_talents_types = 0
    m.no_inventory_access = true
    m.no_points_on_levelup = true
    m.save_hotkeys = true
    m.ai_state = m.ai_state or {}
    m.ai_state.tactic_leash = 100
    m.ai_state.target_last_seen = table.clone(self.ai_state.target_last_seen)
    m.ai_talents = self.stored_ai_talents and self.stored_ai_talents[m.name] or {}

    local main_weapon = self:getInven("MAINHAND") and self:getInven("MAINHAND")[1]
    m.life_regen = (m.life_regen or 0) + (self:attr("nature_summon_regen") or 0)
    m:attr("combat_apr", self:combatAPR(main_weapon))
    m.inc_damage = table.clone(self.inc_damage, true)
    m.resists_pen = table.clone(self.resists_pen, true)
    for _, a in ipairs { "stun_immune", "blind_immune", "pin_immune", "confusion_immune", "numbed" } do
        m:attr(a, self:attr(a))
    end

    if game.party:hasMember(self) then
        m.remove_from_party_on_death = true
        game.party:addMember(m, {
            control = (not no_control) and "full" or "no",
            type = "summon",
            title = _t"Summon",
            orders = { target = true, leash = true, anchor = true, talents = true },
        })
    end

    m:resolve() m:resolve(nil, true)
    m:forceLevelup(self.level)
    game.zone:addEntity(game.level, m, "actor", x, y)
    game.level.map:particleEmitter(x, y, 1, "summon")

    -- 召喚物不逃跑
    m.ai_tactic = m.ai_tactic or {}
    m.ai_tactic.escape = 0
    return m
end

--- 召喚數量上限檢查。原版 checkMaxSummon（gifts.lua:91-119）的移植版，
--- 語意保持一致：**回傳 true 表示「已達上限、不能再召」**。
--- 上限吃靈巧（gifts.lua:105），所以薩滿的 cun 是硬需求不是配味道。
function _M:shamanCheckMaxSummon(silent, div)
    div = div or 1
    local nb = 0
    local function count(act)
        if act.summoner == self and act.wild_gift_summon and not act.wild_gift_summon_ignore_cap then
            nb = nb + 1
        end
    end
    if game.party:hasMember(self) then
        for act, _ in pairs(game.party.members) do count(act) end
    elseif game.level then
        for _, act in pairs(game.level.entities) do if act.summoner then count(act) end end
    end

    local max = util.bound(math.floor(self:combatStatScale("cun", 10 ^ .5, 10)), 1,
        math.max(1, math.floor(self:getCun() / 10)))
    if self:attr("nature_summon_max") then max = max + self:attr("nature_summon_max") end
    max = math.ceil(max / div)

    if nb >= max then
        if not silent then
            game.logPlayer(self, "#PINK#你最多只能同時維持 %d 個召喚物，提高靈巧可以增加上限。#LAST#", max)
        end
        return true, nb, max
    end
    return false, nb, max
end

function _M:postUseTalent(ab, ret, silent)
    local r = base_postUseTalent(self, ab, ret, silent)

    -- 觸發任何銘文 → 累積 1 點符文充能。
    -- getRunecharge/incRunecharge 由 data/resources.lua 的 defineResource 生成；
    -- 沒學 T_RUNE_CHARGE_POOL 的角色 getter 恆回 0（ActorResource.lua:87-94），
    -- 所以這裡要用 knowTalent 擋掉，不然非本職業的角色會被無謂地 inc。
    if ret and ab.is_inscription and self:knowTalent(self.T_RUNE_CHARGE_POOL) then
        self:incRunecharge(1)
        self:runewrightSyncResonances()
    end

    return r
end

return _M
