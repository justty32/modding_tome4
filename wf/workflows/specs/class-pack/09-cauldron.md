# 釜藥 — `spell/cauldron` ｜狀態：待審

← [class-pack](README.md)｜[數值基準](../../class-and-talents/03-balance.md)

## 本輪變更

> 第 1 輪：從 `data/talents/spells/cauldron.lua`（160 行）反寫。女巫的新增樹之二。

## 樹層級

| 欄位 | 內容 |
|---|---|
| 樹 id | `spell/cauldron` |
| 中文名 | 釜藥 |
| class / generic | class |
| 定位 | 區域控場 + **毒/疾病催化** + 全系放大器 |
| **原版對照樹**（提案）| `wild-gift/slime`／`corruption/blight`——同為自然/毒系的範圍與 DoT 催化 |
| 資源預算 | 沸釜 20 ＋ 催化 16 ＋ 苦湯 24 ＝ 60 法力 |
| 數值合規 | 全樹用 `combatTalentScale` / `combatTalentSpellDamage`，符合基準 |

## 天賦

### 1. 沸釜 `T_CP_BOILING_CAULDRON` ｜狀態：待審

| 欄位 | 內容 |
|---|---|
| 位階 | 1 ｜模式 `activated` |
| 效果 | 半徑 2：**敵人受自然傷害、友方回復生命** |
| 數值 | 傷害 `combatTalentSpellDamage(t, 25, 150)`；治療 `(t, 15, 75)`，兩者都乘賢者釜火 |
| 成本／冷卻 | 法力 20／10 |
| **實作疑點** | 名字叫「沸釜」、描述說「潑灑」，但**它是一次性的瞬發範圍**，不是持續地面區域。原 spec（`class-pack-design.md`）寫的是「放置短持續地面區域」——**實作與設計不符** |
| 建議 | 二選一：① 改用 `game.level.map:addEffect` 做成真正的地面區域（對照 `gifts/summon-utility.lua` 的 Jelly Spread）；② 改名改描述，承認它是瞬發 |
| **原版對照**（提案）| 若做成地面區域 → Jelly Spread；若維持瞬發 → `spell/nature` 的範圍治療/傷害混合技 |
| 暫用圖示 | `talents/acidic_spray.png` |
| **驗收探測**（提案）| 範圍內敵人掉血、友方（召喚物或隊友）回血；**確認是一次性還是持續**——站在原地看下一回合還有沒有傷害 |

### 2. 催化 `T_CP_CATALYZE` ｜狀態：待審

| 欄位 | 內容 |
|---|---|
| 位階 | 2 ｜模式 `activated` |
| 效果 | 單體自然傷害，**目標每有 1 個毒/疾病效果傷害提高** |
| 數值 | 基礎 `combatTalentSpellDamage(t, 35, 180)`；每效果 `combatTalentScale(t, 0.25, 0.55, 0.75)` |
| 成本／冷卻 | 法力 16／8 |
| **強度風險** | 每個毒/疾病 **+55%**（滿級），**且無上限**。堆 4 個毒就是 3.2 倍。同樣違反禁區第 1 條，且倍率比黑月契印更陡 |
| 建議 | 加計數上限，或把每效果加成降到 0.15–0.35 |
| 計數實作 | `poisonDiseaseCount` 過濾 `e.subtype.poison or e.subtype.disease`，寫得對 |
| **原版對照**（提案）| `corruption/blight` 的 Blight 催化系／`cunning/poisons` 的引爆技 |
| 暫用圖示 | `talents/toxic_death.png` |
| **驗收探測**（提案）| 目標 0 / 2 / 4 個毒效果各打一次，傷害線性成長；確認上限有無 |

### 3. 苦湯 `T_CP_BITTER_BREW` ｜狀態：待審

| 欄位 | 內容 |
|---|---|
| 位階 | 3 ｜模式 `activated` |
| 效果 | 錐形範圍（半徑 5）自然傷害 + 機率致盲或混亂 |
| 數值 | 傷害 `combatTalentSpellDamage(t, 30, 145)`；觸發機率 `combatTalentScale(t, 15, 35, 0.75)`% |
| 成本／冷卻 | 法力 24／12 |
| **實作疑點** | 判定寫成 `if rng.percent(P) and canBe(blind) then ... elseif rng.percent(P) and canBe(confusion) then ...`——**兩次獨立擲骰**，實際觸發任一效果的機率是 `P + (1-P)*P`，不是 `P`。滿級 35% 會變成約 **58%**，描述說的是 35% |
| 建議 | 改成一次擲骰再選效果，或把描述改對 |
| 控制 | 有 `canBe` + `apply_power`，符合禁區第 4 條 |
| **原版對照**（提案）| `wild-gift/slime` 的錐形噴灑系 |
| 暫用圖示 | `talents/acidic_skin.png` |
| **驗收探測**（提案）| 對同一目標重複施放 N 次，統計實際致盲/混亂次數，比對描述的機率——**這是上面那個疑點的回歸測試** |

### 4. 賢者釜火 `T_CP_SAGE_CAULDRON_FIRE` ｜狀態：待審

| 欄位 | 內容 |
|---|---|
| 位階 | 4 ｜模式 `passive` |
| 效果 | 提升草藥與釜藥全系的治療與傷害 |
| 數值 | `combatTalentScale(t, 0.08, 0.28, 0.75)`，即 8–28%，屬「中幅」 |
| **實作特殊** | 沒有 `passives`——由各技能的 `sageBonus()` / `sageCauldronBonus()` helper 主動查詢。
**注意：`herbalism.lua` 與 `cauldron.lua` 各自定義了一份同樣的 helper**（名字不同、內容相同），這是重複程式碼 |
| 影響範圍 | 女巫魔藥、生命藥露、沸釜、催化、苦湯——**五個技能，跨兩棵樹** |
| **原版對照**（提案）| 樹頂的「強化本系」被動，如 `spell/fire` 的 Fire Alchemy |
| 暫用圖示 | `talents/elemental_harmony.png` |
| **驗收探測**（提案）| 學前學後，五個受影響技能**逐一**比對數值，比值都應等於 `1 + getPower` |

## 聯動矩陣

| 來源 | 影響 | 怎麼影響 | 怎麼驗 |
|---|---|---|---|
| 賢者釜火 | 本樹三技 + 草藥兩技 | 乘算加成，跨樹 | 五個技能逐一比對 |
| **針偶**（[08](08-hexcraft.md)）| 沸釜、催化、苦湯 | 對標記目標的自然傷害乘算 | 有無標記各打一次 |
| 苦湯的致盲/混亂 | **黑月契印**（[08](08-hexcraft.md)）| 增加負面效果計數 → 黑月傷害提高 | 苦湯後打黑月 |
| 女巫魔藥的中毒（[07](07-herbalism.md)）| **催化** | 提供催化的倍率來源 | 先魔藥再催化 vs 直接催化 |
| 賢者釜火 × 針偶 × 草藥大師 | 女巫魔藥 | **三層乘算** | 見 [07](07-herbalism.md) 待議 2 |

女巫三棵樹的聯動非常密：**針偶標記 → 魔藥/苦湯鋪毒 → 催化引爆 → 黑月收割**。
這個循環是設計亮點，但也是三層乘算堆疊的來源。

## 待議

1. **沸釜是瞬發還是地面區域？** 實作與原 spec 不符，要對齊哪一邊？
2. **催化的無上限疊層**（每效果 +55%）。
3. **苦湯的雙重擲骰**讓實際機率遠高於描述。改判定還是改描述？
4. `sageBonus` helper 在兩個檔案裡重複定義。實作階段要不要抽出去？
