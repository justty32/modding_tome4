# 盧恩精通 — `spell/runic-mastery` ｜狀態：待審

← [class-pack](README.md)｜[數值基準](../../class-and-talents/03-balance.md)

## 本輪變更

> 第 1 輪：從 `data/talents/spells/runic-mastery.lua`（59 行）反寫。

## 樹層級

| 欄位 | 內容 |
|---|---|
| 樹 id | `spell/runic-mastery` |
| 中文名 | 盧恩精通 |
| class / generic | class |
| 起手解鎖 | true，mastery 0.3 |
| 定位 | 純被動的**放大器**：抬高充能天花板、強化銘文，並開啟整個「共鳴」子系統 |
| **原版對照樹**（提案）| `spell/spellcraft`／`cunning/lore` 這類「不直接輸出、只放大其他樹」的被動樹 |
| 資源預算 | 無消耗 |

## 天賦

### 1. 符文容量 `T_RW_RUNIC_MASTERY` ｜狀態：待審

| 欄位 | 內容 |
|---|---|
| 位階 | 1 |
| 模式 | `passive` |
| 效果 | 提高 `max_runecharge`，並提高銘文的屬性加成 |
| 數值（現況）| 上限 `floor(level*3)`；銘文加成 `level*0.05` ← **A1 寫死** |
| 數值（建議）| 上限 `combatTalentScale(t, 3, 15, 0.75)`；銘文加成 `combatTalentScale(t, 5, 25, 0.75)/100` |
| **原版對照**（提案）| `Spellcraft`——同為純數值放大的起手被動 |
| 暫用圖示 | `talents/spellcraft.png` |
| **驗收探測**（提案）| `probe state` 學前學後對照 `max_runecharge`；銘文加成驗 `inscriptions_stat_multiplier`（原版讀取點在 `M/mod/class/interface/ActorInscriptions.lua:143-144`，已複驗）|

### 2. 共鳴之心 `T_RW_RESONANT_MIND` ｜狀態：待審

| 欄位 | 內容 |
|---|---|
| 位階 | 2 |
| 模式 | `passive`，`points = 1`（開關型）|
| 效果 | 開啟共鳴機制：身上銘文組合符合特定條件時自動獲得額外效果 |
| 數值 | 無自身數值；共鳴定義在 `data/lib/resonance_defs.lua` |
| 機制 | `callbackOnActBase` 每回合呼叫 `runewrightSyncResonances()`。用回合檢查點而非 `postUseTalent` 的理由：**玩家換銘文不會經過 `postUseTalent`** |
| **原版對照**（提案）| 沒有直接對照。「依裝備組合給湧現效果」是自訂機制，需在審核時討論 |
| 暫用圖示 | `talents/arcane_supremacy.png` |
| **驗收探測**（提案）| 裝上兩個構成共鳴的銘文 → `lua 'print(#game.player:runewrightResonances())'` 應 > 0；拔掉一個 → 下一回合應歸零。**必須驗「換裝備後一回合內生效」**，那正是這個設計選擇要解決的問題 |

`points = 1` 的開關型天賦是原版有的形制，但要確認升級畫面顯示正常（1/1 而非 1/5）。

## 聯動矩陣

| 來源 | 影響 | 怎麼影響 | 怎麼驗 |
|---|---|---|---|
| 符文容量 | 盧恩銘刻全樹 | 抬高充能上限＝抬高充能爆發的傷害天花板 | 學滿前後測爆發最大值 |
| 符文容量 | 銘文（原版系統）| `inscriptions_stat_multiplier` | 換上有 `inc_stat` 的銘文，比對屬性 |
| **共鳴之心** | **提爾之族・曼納茲** | 曼納茲的法術強度加成**完全依賴**共鳴之心（見 [06](06-futhark-tyr.md)）| 只學曼納茲不學共鳴之心，法術強度應無變化 |
| 共鳴之心 | 提爾之族・奧薩拉 | 奧薩拉的抗性依共鳴數量計算 | 共鳴 0 vs 2 各施放一次 |
| 共鳴之心 | 符文盤 UI | 符文盤顯示共鳴狀態 | 開盤看得到 |

## 待議

1. 這棵樹只有 2 個天賦（README 的 A7）。作為一棵吃職業點的 class 樹，投入天花板很低。
2. 共鳴的內容（`resonance_defs.lua`，83 行）**這輪沒有反寫**——它是一份資料表，
   要不要單獨開一份文件審？
