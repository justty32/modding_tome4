-- 薩滿（Shaman）—— Esoterica 底下第四個 subclass。
--
-- 設計文件：wf/workflows/specs/class-pack/shaman/README.md
--
-- 兩件不是配味道、是硬需求的事：
--   1. cun 必須是次要屬性——召喚上限吃靈巧
--      （M/data/talents/gifts/gifts.lua:105 的 floor(getCun()/10)）。
--   2. 起手只解鎖 5 棵樹。類別點 1→50 級**只有 3 點**
--      （M/mod/class/Actor.lua:3958-3960 只在 10/20/34 級各給 1），
--      所以鎖住的 5 棵樹玩家一輩子只解得開 3 棵——那是刻意的特化選擇。
--
-- wild-gift 系不需要資源池天賦：自然平衡永遠可用，
-- 原版 Summoner 的起手天賦裡也沒有任何 pool（M/data/birth/classes/wilder.lua:88-93）。

local ActorTalents = require "engine.interface.ActorTalents"

newBirthDescriptor {
    type = "subclass",
    name = "Shaman",
    desc = {
        "薩滿與荒野中的精魂締約：把牠們附在身上、召到身邊、釘在地上。",
        "他們同時只能附一種精魂之體，卻能讓整片戰場都站在自己這邊。",
        "#GOLD#屬性修正：",
        "#LIGHT_BLUE# * +0 力量、+0 敏捷、+1 體質",
        "#LIGHT_BLUE# * +0 魔法、+5 意志、+3 靈巧",
        "#GOLD#每級生命：#LIGHT_BLUE# +0",
    },
    power_source = { nature = true },
    stats = { wil = 5, cun = 3, con = 1 },
    talents_types = {
        -- 起手解鎖的 5 棵：一套完整能打的配置
        ["wild-gift/spirit-sky"]     = { true, 0.3 },
        ["wild-gift/spirit-forest"]  = { true, 0.3 },
        ["wild-gift/spirit-high"]    = { true, 0.3 },
        ["wild-gift/totem-war"]      = { true, 0.3 },
        ["wild-gift/war-song"]       = { true, 0.3 },
        -- 鎖住的 5 棵：特化方向，用 3 點類別點挑 3 個
        ["wild-gift/spirit-sea"]     = { false, 0.3 },
        ["wild-gift/spirit-waste"]   = { false, 0.3 },
        ["wild-gift/spirit-desert"]  = { false, 0.3 },
        ["wild-gift/totem-peace"]    = { false, 0.3 },
        ["wild-gift/totem-nature"]   = { false, 0.3 },
        -- 通用樹
        ["cunning/survival"]         = { true, 0.0 },
        ["technique/combat-training"] = { true, 0.0 },
    },
    talents = {},   -- 起手天賦在 hooks/load.lua 裡動態補（樹還沒到齊時不能寫死 id）
    copy = {
        max_life = 100,
        life_rating = 10,
        resolvers.auto_equip_filters {
            MAINHAND = { type = "weapon", subtype = "mindstar" },
            OFFHAND = { type = "weapon", subtype = "mindstar" },
        },
        resolvers.equipbirth {
            { type = "weapon", subtype = "mindstar", name = "mossy mindstar", autoreq = true, ego_chance = -1000 },
            { type = "armor", subtype = "light", name = "rough leather armour", autoreq = true, ego_chance = -1000 },
        },
        power_source = { nature = true },
    },
    experience = 1.0,
}

-- 掛進 Esoterica 的可選清單。
-- 寫在這裡而不是改 esoterica.lua，是為了讓薩滿完全是「加上去的」——
-- 這個檔案沒載入時，其餘三個 subclass 完全不受影響。
local eso = getBirthDescriptor("class", "Esoterica")
if eso then eso.descriptor_choices.subclass.Shaman = "allow" end
