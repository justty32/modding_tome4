# 盧恩銘刻 — `spell/runecraft` ｜狀態：待審

← [class-pack](README.md)｜[設計規則](../../class-and-talents/01-design.md)｜[數值基準](../../class-and-talents/03-balance.md)

## 本輪變更

> 第 1 輪：從 `data/talents/spells/runecraft.lua`（127 行）反寫。數值照實填，
> 原版對照組與驗收探測是我補的提案。

## 樹層級

| 欄位 | 內容 |
|---|---|
| 樹 id | `spell/runecraft` |
| 中文名 | 盧恩銘刻 |
| class / generic | class |
| 起手解鎖 | true，mastery 0.3 |
| 定位 | Runewright 的**資源引擎**——產生與消耗 `runecharge`。防護交給 Algiz，這棵樹不碰 |
| **原版對照樹**（提案）| `spell/aether`／`spell/arcane`——同樣是「基礎奧術輸出＋資源操作」的起手樹 |
| 資源預算 | 一輪戰鬥：銘刻 1 次（12 法力）＋符文箭 2–3 次（各 15）＋充能爆發 1 次（20）≈ 80 法力 |

## 天賦

### 1. 銘刻符文 `T_RW_ENGRAVE_RUNE` ｜狀態：待審

| 欄位 | 內容 |
|---|---|
| 位階 | 1 |
| 模式 | `activated` |
| 效果 | 自身獲得符文充能，並在 5 回合內提升法術強度 |
| 數值（現況）| 充能 `1 + floor(level/2)`；法術強度 `5 + level*4` ← **A1 寫死** |
| 數值（建議）| 充能維持；法術強度改 `combatTalentScale(t, 9, 25, 0.75)` |
| 成本 | 法力 12 |
| 冷卻 | 6 |
| **原版對照**（提案）| `spell/arcane` 的 Arcane Power——同為自身法術強度 buff。差別是本技附帶產資源 |
| 暫用圖示 | `talents/arcane_power.png`（現況）|
| **驗收探測**（提案）| `probe learn T_RW_ENGRAVE_RUNE` → `lua 'game.player:forceUseTalent(game.player.T_RW_ENGRAVE_RUNE,{ignore_energy=true})'` → `lua 'print(game.player:getRunecharge(), game.player:combatSpellpower())'`。預期：充能 > 0，且法術強度比施放前高 |

檔案裡有一段重要的引擎註解：**不可用 `arcane_power` 粒子配 `particleEmitter`**，
它的更新函式無條件 `emit`、永遠 `isAlive()`，會永久留在地圖上
（`engine/Map.lua:1488-1496`）。已改用 `ball_arcane`。這條值得抽出來進 `docs/knowledge/`。

### 2. 符文箭 `T_RW_RUNIC_BOLT` ｜狀態：待審

| 欄位 | 內容 |
|---|---|
| 位階 | 2 |
| 模式 | `activated` |
| 效果 | 單體奧術彈道，附帶 1 點充能 |
| 數值 | 傷害 `20 + combatTalentSpellDamage(t, 15, 180)` ← 符合基準 |
| 成本 | 法力 15 |
| 冷卻 | 4 |
| **原版對照**（提案）| `Manathrust`（`spells/arcane.lua:39`）——檔案註解已自承照抄其形制。差別是本技產 1 充能 |
| 暫用圖示 | `talents/manathrust.png` |
| **驗收探測**（提案）| `probe attack` 前後對照：對同一目標施放，`logmirror` 要出現奧術傷害；`getRunecharge()` +1 |

### 3. 充能爆發 `T_RW_RUNE_DISCHARGE` ｜狀態：待審

| 欄位 | 內容 |
|---|---|
| 位階 | 3 |
| 模式 | `activated` |
| 效果 | 消耗**全部**充能，以自身為中心半徑 3 範圍奧術傷害，傷害隨充能數線性放大 |
| 數值 | 每點充能 `6 + combatTalentSpellDamage(t, 4, 40)` ← 符合基準 |
| 成本 | 法力 20 |
| 冷卻 | 12 |
| 特殊 | `on_pre_use` 擋住零充能施放，不讓玩家白花冷卻 |
| **原版對照**（提案）| 沒有直接對照——「消耗自訂資源做倍率爆發」是自訂機制。**需在審核時討論上限**：充能上限由盧恩精通決定，最高可到多少倍？ |
| 暫用圖示 | `talents/arcane_vortex.png` |
| **驗收探測**（提案）| 先 `incRunecharge(5)` 再施放，比對傷害是否約為單點的 5 倍；施放後 `getRunecharge()` 應為 0；零充能時 `on_pre_use` 應回 false |

## 聯動矩陣

| 來源 | 影響 | 怎麼影響 | 怎麼驗 |
|---|---|---|---|
| 銘刻符文 / 符文箭 | 充能爆發 | 提供爆發的倍率來源 | 充能 0 vs 5 各爆一次，比傷害 |
| 盧恩精通・符文容量 | 本樹全部 | 提高充能上限＝提高爆發天花板 | 學滿容量前後各測爆發最大傷害 |
| 弗雷之族・菲胡 | 充能爆發 | **搶資源**——兩者都消耗全部充能 | 設計問題，見待議 |
| 提爾之族・提瓦茲 / 奧薩拉 | 充能爆發 | 同上，三個技能搶同一池充能 | 同上 |

## 待議

1. **四個技能搶同一池充能**（充能爆發、菲胡、提瓦茲、奧薩拉都是「消耗全部」）。
   這是設計意圖（逼玩家選擇）還是設計事故？如果是意圖，要在描述裡講清楚；
   如果不是，至少要有一個改成消耗固定量。
2. 這棵樹只有 3 個天賦（見 README 的 A7）。要不要補第 4 個？
