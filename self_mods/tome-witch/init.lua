long_name = "Witch"
short_name = "witch"
for_module = "tome"
-- 必須讓 engine.version_nearly_same({1,7,6}, version) 為真，否則 addon 被靜默移除
-- （engine/Module.lua:390 → :595，全程沒有錯誤訊息）
version = { 1, 7, 6 }
addon_version = { 0, 2, 0 }
-- weight 不可省略：engine/Module.lua:437 直接 a.weight < b.weight，
-- nil 會讓整個 addon 清單的 table.sort 拋錯，拖垮使用者所有 addon。
weight = 100
author = { "tome4-modkit" }
homepage = "-"
description = [[女巫（Witch）——以草藥、魔藥與詛咒森林為核心的全新職業。

她們以藥草知識強化自身，調配腐蝕魔藥與解毒藥露，並喚醒女巫森林的荊棘與怨念。
三棵完整技能樹分別提供續戰、魔藥攻防與森林詛咒。]]
tags = { "class", "nature" }

data = true      -- 掛 data/ → /data-witch/（私有掛載點，需手動 loadDefinition）
hooks = true     -- 掛 hooks/ → 用 ToME:load 手動註冊定義
