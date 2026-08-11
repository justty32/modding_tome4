# 銘文學識 — `spell/inscription-lore` ｜狀態：待審

← [class-pack](README.md)｜[數值基準](../../class-and-talents/03-balance.md)

## 本輪變更

> 第 1 輪：從 `data/talents/spells/inscription-lore.lua`（57 行）反寫。

## 樹層級

| 欄位 | 內容 |
|---|---|
| 樹 id | `spell/inscription-lore` |
| 中文名 | 銘文學識 |
| class / generic | **generic**（吃通用點 `unused_generics`，不是職業點）|
| 起手解鎖 | true，mastery 0.2 |
| 定位 | 銘文欄位擴充 + 符文盤 UI 入口 |
| **原版對照樹**（提案）| `cunning/survival`、`technique/combat-training` 這類「泛用生活機能」的通用樹 |
| 資源預算 | 無消耗 |

## 天賦

### 1. 銘文擴容 `T_RW_INSCRIPTION_LORE` ｜狀態：待審

| 欄位 | 內容 |
|---|---|
| 位階 | 1 |
| 模式 | `passive` |
| 效果 | 3 點時獲得 1 個額外銘文欄位 |
| 數值（現況）| `getTalentLevelRaw(t) >= 3 and 1 or 0` ← **階梯式，不是 scale** |
| 判定 | 這裡的寫死是**可接受的**：欄位數是整數，不適合連續曲線。原版 `max_inscriptions` 預設 3（`M/mod/class/interface/ActorInscriptions.lua:30`）|
| **問題** | **5 點的天賦只在第 3 點有回報**，第 4、5 點完全沒有效果。這是設計缺陷還是刻意？ |
| **原版對照**（提案）| 原版沒有「用天賦加銘文欄位」的先例——欄位靠等級與職業給。需在審核時討論這個能力的強度定位 |
| 暫用圖示 | `talents/arcane_cunning.png` |
| **驗收探測**（提案）| `probe learn` 到 3 點，`lua 'print(game.player.max_inscriptions)'` 應 +1；點到 4、5 應無變化（確認現況），或改設計後應繼續增加 |

### 2. 符文盤 `T_RW_RUNEBOARD` ｜狀態：待審

| 欄位 | 內容 |
|---|---|
| 位階 | 1（與銘文擴容同階）|
| 模式 | `activated`，`points = 1`，`no_energy`，`no_npc_use` |
| 效果 | 開啟自訂 UI：看目前銘文、哪些共鳴在運作、換上背包某個銘文後共鳴會怎麼變 |
| 數值 | 無 |
| 成本／冷卻 | 無 |
| 設計註記 | 刻意不設 `is_spell`——這只是查表，不該被沉默／法術失敗率／反魔干擾。建角時自動學會，不花點數 |
| **原版對照** | `cursed/cursed-aura.lua:255-258` 的「褻瀆之觸」——同為 `no_energy` + `action` 裡 `registerDialog`。**這條檔案裡已寫，是既有事實不是提案** |
| 暫用圖示 | `talents/rune_of_the_rift.png` |
| **驗收探測**（提案）| `lua` 呼叫 `forceUseTalent` 後 `game.dialogs` 應多一個；沉默狀態下仍能開啟 |

## 聯動矩陣

| 來源 | 影響 | 怎麼影響 | 怎麼驗 |
|---|---|---|---|
| 銘文擴容 | 共鳴系統 | 多一個欄位＝多一個湊共鳴的位置 | 擴容前後可達成的共鳴組合數 |
| 符文盤 | 共鳴之心 | 沒學共鳴之心時，盤面應顯示「無共鳴」而不是崩潰 | 只學符文盤、不學共鳴之心，開盤 |

## 待議

1. **銘文擴容的第 4、5 點沒有任何效果。** 要改成階梯給多次（例如 3 點 +1、5 點 +2），
   還是把 `points` 降成 3？
2. 這棵樹只有 2 個天賦，其中一個還是純 UI（README 的 A7）。
3. 它是 generic 樹，但內容完全是 Runewright 專屬。其他 subclass 拿不到也用不到——
   放 generic 的理由是什麼？
