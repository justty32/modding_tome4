# 草藥 — `spell/herbalism` ｜狀態：待審

← [class-pack](README.md)｜[數值基準](../../class-and-talents/03-balance.md)

## 本輪變更

> 第 1 輪：從 `data/talents/spells/herbalism.lua`（175 行）反寫。這是從舊 `tome-witch`
> 沿用過來的樹，`short_name` 保留 `WITCH_` 前綴（其餘新內容用 `CP_`）。

## 樹層級

| 欄位 | 內容 |
|---|---|
| 樹 id | `spell/herbalism` |
| 中文名 | 草藥 |
| class / generic | class |
| 定位 | 女巫的**續航與基礎輸出**：毒傷、治療、抗毒抗病 |
| **原版對照樹**（提案）| `wild-gift/mucus`／`corruption/vim` 這類「毒 + 續航」樹；治療部分對照 `spell/nature` 的 Nature's Touch |
| 資源預算 | 魔藥 12 ×N ＋ 藥露 15，法力壓力低 |
| 數值合規 | **本樹全部使用 `combatTalentScale` / `combatTalentSpellDamage`，符合基準第一原則**（與 Runewright 系相反）|

## 天賦

### 1. 藥草知識 `T_WITCH_HERB_LORE` ｜狀態：待審

| 欄位 | 內容 |
|---|---|
| 位階 | 1 ｜模式 `passive` |
| 效果 | 毒與疾病免疫、治療效果提升 |
| 數值 | 免疫 `combatTalentScale(t, 12, 36, 0.75)/100`；治療 `combatTalentScale(t, 5, 20, 0.75)/100` |
| 對照基準 | 免疫 12–36% ≈ 基準的「中幅」；治療 5–20% 介於微幅與中幅之間。**皆在合理帶內** |
| **原版對照**（提案）| `wild-gift/harmony` 的抗性被動、`cunning/survival` 的 Poison Resistance |
| 暫用圖示 | `talents/infusion__wild.png` |
| **驗收探測**（提案）| `probe state` 學前學後比 `poison_immune` / `disease_immune` / `healing_factor` |

### 2. 女巫魔藥 `T_WITCH_BREW` ｜狀態：**需改**（見 A2）

| 欄位 | 內容 |
|---|---|
| 位階 | 2 ｜模式 `activated` |
| 效果 | 擲出毒藥瓶，單體毒傷 |
| 數值 | `20 + combatTalentSpellDamage(t, 15, 150)`，再乘草藥大師與賢者釜火加成 |
| 成本／冷卻 | 法力 12／6 |
| **問題（README A2）** | 用 `DamageType.POISON` 打出去。原版 `M/data/damage_types.lua:1809`：POISON 的 projector **只造成 `dam/6` 的立即自然傷害**，其餘靠 `EFF_POISONED` 分 5 回合。但 `info` 用 `damDesc("NATURE", 全額)`——**玩家看到的立即傷害是實際的 6 倍** |
| 建議 | 二選一：① 描述改寫成「立即 X，5 回合共 5X」；② 改用 `DamageType.NATURE` 打全額再自己掛毒 |
| **原版對照**（提案）| `wild-gift/mucus` 的 Acid Spray／`corruption` 的毒系彈道 |
| 暫用圖示 | `talents/slime_spit.png` |
| **驗收探測**（提案）| 打一隻怪，記錄**立即**掉血與後續 5 回合掉血。立即值應等於描述值——**這一條就是 A2 的回歸測試** |

### 3. 生命藥露 `T_WITCH_LIFE_DRAUGHT` ｜狀態：待審

| 欄位 | 內容 |
|---|---|
| 位階 | 3 ｜模式 `activated` |
| 效果 | 立即治療 + 5 回合再生 |
| 數值 | 立即 `40 + combatTalentSpellDamage(t, 30, 200)`；再生 `8 + level*4` ← **再生值寫死**，建議 `combatTalentScale(t, 12, 28, 0.75)` |
| 成本／冷卻 | 法力 15／10 |
| **原版對照**（提案）| `spell/nature` 的 Nature's Touch。**強度需比對**：10 冷卻的自我治療在原版是什麼水準 |
| 暫用圖示 | `talents/infusion__regeneration.png` |
| **驗收探測**（提案）| 先扣血，施放後生命應立即上升；`hasEffect(EFF_REGENERATION)`；之後 5 回合持續回血 |

### 4. 草藥大師 `T_WITCH_MASTER_HERBALIST` ｜狀態：待審

| 欄位 | 內容 |
|---|---|
| 位階 | 4 ｜模式 `passive` |
| 效果 | 提升女巫魔藥傷害與生命藥露回復量 |
| 數值 | `combatTalentScale(t, 5, 25, 0.75)/100`，即 5–25%，屬基準「中幅」 |
| **實作特殊** | 沒有 `passives` 函式——由魔藥／藥露的 `getDamage` / `getHeal` 主動查詢
（`self:knowTalent(T_WITCH_MASTER_HERBALIST)` 後乘上去）。**與曼納茲同一種形制**，可接受但要驗 |
| **原版對照**（提案）| 各職業樹頂端的「強化本樹」被動，如 `spell/fire` 的 Fire Alchemy |
| 暫用圖示 | `talents/vulnerability_poison.png` |
| **驗收探測**（提案）| 學前學後各施放一次魔藥與藥露，數值比值應等於 `1 + getStrength` |

## 聯動矩陣

| 來源 | 影響 | 怎麼影響 | 怎麼驗 |
|---|---|---|---|
| 草藥大師 | 女巫魔藥、生命藥露 | 乘算加成 | 學前學後比值 |
| **賢者釜火**（[09](09-cauldron.md)）| 女巫魔藥、生命藥露 | **跨樹**乘算加成（`sageCauldronBonus`）| 學釜火前後比值 |
| **針偶**（[08](08-hexcraft.md)）| 女巫魔藥 | 對被標記目標的毒/自然/暗影傷害額外乘算 | 有無針偶標記各打一次 |
| 草藥大師 + 賢者釜火 + 針偶 | 女巫魔藥 | **三層乘算疊加** | 三個都上時的總倍率——見待議 |

## 待議

1. **A2 的兩個選項要選一個。**
2. **三層乘算疊加**（草藥大師 × 賢者釜火 × 針偶）滿級時總倍率是多少？
   `1.25 × 1.28 × 1.38 ≈ 2.2 倍`。乘算堆疊在原版是很少見的——要不要改成加算？
3. 這棵樹沿用 `WITCH_` 前綴而非 `CP_`，與 README 的前綴規則不一致。
   是相容性考量（舊存檔）還是漏改？
