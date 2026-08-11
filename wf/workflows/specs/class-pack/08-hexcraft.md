# 咒術 — `spell/hexcraft` ｜狀態：待審

← [class-pack](README.md)｜[數值基準](../../class-and-talents/03-balance.md)

## 本輪變更

> 第 1 輪：從 `data/talents/spells/hexcraft.lua`（161 行）反寫。這是女巫的新增樹之一。

## 樹層級

| 欄位 | 內容 |
|---|---|
| 樹 id | `spell/hexcraft` |
| 中文名 | 咒術 |
| class / generic | class |
| 定位 | debuff、標記、**負面狀態數量收益**——先鋪狀態，再用黑月契印一次收割 |
| **原版對照樹**（提案）| `cursed/gloom`／`corruption/hexes`——同為「詛咒 + 依負面狀態數量放大」的樹 |
| 資源預算 | 惡眼 14 ＋ 針偶 18 ＋ 三重咒 28 ＋ 黑月 34 ＝ 94 法力（一輪打滿）|
| 數值合規 | 全樹使用 `combatTalentScale` / `combatTalentSpellDamage`，符合基準 |

## 天賦

### 1. 惡眼 `T_CP_EVIL_EYE` ｜狀態：待審

| 欄位 | 內容 |
|---|---|
| 位階 | 1 ｜模式 `activated` |
| 效果 | 單體詛咒：降低命中與三系豁免 |
| 數值 | 命中 `combatTalentSpellDamage(t, 8, 30)`；豁免 `combatTalentSpellDamage(t, 6, 24)`；持續 `combatTalentScale(t, 4, 7, 0.75)` |
| **實作疑點** | 用 `combatTalentSpellDamage` 算**非傷害**的數值（命中／豁免降低量）。能跑，但語意不對——那個函式吃 `combatSpellpower` 並過 `rescaleDamage`，用在減益量上曲線會怪 |
| 建議 | 改 `combatTalentScale(t, 8, 30, 0.75)` |
| 成本／冷卻 | 法力 14／8 |
| 控制 | 有 `apply_power = combatSpellpower()`，會過豁免 |
| **原版對照**（提案）| `corruption/hexes` 的 Burning Hex 系／`cursed` 的 Curse of Defenselessness |
| 暫用圖示 | `talents/curse_of_defenselessness.png` |
| **驗收探測**（提案）| 對目標施放後 `hasEffect(EFF_CP_EVIL_EYE)`；目標命中與豁免下降（打自己人比對，或看 `logmirror` 的命中率變化）|

### 2. 針偶 `T_CP_PIN_DOLL` ｜狀態：待審

| 欄位 | 內容 |
|---|---|
| 位階 | 2 ｜模式 `activated` |
| 效果 | 標記目標；**你**對它造成的毒／自然／暗影傷害提高 |
| 數值 | 加成 `combatTalentScale(t, 15, 38, 0.75)`%；持續 `combatTalentScale(t, 4, 6, 0.75)` |
| 對照基準 | 15–38% 落在「中幅偏高」。但它是**乘算**且跨三棵樹生效，實際權重比數字大 |
| 成本／冷卻 | 法力 18／10 |
| **實作特殊** | 加成由各技能的 helper（`pinDollBonus`）主動查詢，且檢查 `eff.src == self`——**只有標記者自己吃得到**，寫得對 |
| **原版對照**（提案）| `corruption` 的 Vulnerability 系標記 |
| 暫用圖示 | `talents/curse_of_vulnerability.png` |
| **驗收探測**（提案）| 有／無標記各打一次女巫魔藥，傷害比值應等於 `1 + power/100`；**用第二個角色標記同一目標，本角色不應吃到加成**（驗 `eff.src` 判定）|

### 3. 三重咒 `T_CP_TRIPLE_CURSE` ｜狀態：待審

| 欄位 | 內容 |
|---|---|
| 位階 | 3 ｜模式 `activated` |
| 效果 | 半徑 2 範圍施加**較弱**的惡眼 |
| 數值 | 命中 `combatTalentSpellDamage(t, 5, 20)`；豁免 `(t, 4, 16)`；持續 `combatTalentScale(t, 3, 5, 0.75)` |
| 成本／冷卻 | 法力 28／14 |
| 設計 | 用 `friendlyfire = false` + `reactionToward < 0` 雙重過濾友方，寫得保守 |
| **實作疑點** | 與惡眼共用 `EFF_CP_EVIL_EYE`。**後施放的會覆蓋先施放的**——單體惡眼打完再放三重咒，強效果會被弱效果蓋掉。這是 bug 還是可接受？ |
| **原版對照**（提案）| `corruption/hexes` 的範圍詛咒 |
| 暫用圖示 | `talents/curse_of_death.png` |
| **驗收探測**（提案）| ① 對一群怪施放，每隻都應有效果；② **先單體惡眼再三重咒，檢查效果強度有沒有被降級**——這是上面那個疑點的回歸測試 |

### 4. 黑月契印 `T_CP_BLACK_MOON_SEAL` ｜狀態：待審

| 欄位 | 內容 |
|---|---|
| 位階 | 4 ｜模式 `activated` |
| 效果 | 單體暗影傷害，**目標每有 1 個負面效果傷害提高** |
| 數值 | 基礎 `combatTalentSpellDamage(t, 45, 220)`；每效果 `combatTalentScale(t, 0.10, 0.22, 0.75)` |
| 成本／冷卻 | 法力 34／16 |
| **強度風險** | 加成**無上限**。負面效果數量在後期可以堆很高（毒、疾病、惡眼、致盲、混亂…），
滿級每個 +22%，堆 8 個就是 **2.76 倍**。違反 [03-balance](../../class-and-talents/03-balance.md) 禁區第 1 條「不做無上限疊層」 |
| 建議 | 加計數上限（例如最多算 5 個），並把上限寫進 `info` |
| 計數實作 | `detrimentalCount` 過濾 `status == "detrimental"` 且 `type ~= "other"`，寫得算嚴謹 |
| **原版對照**（提案）| `cursed` 的 Dominate／依 debuff 數量放大的終結技 |
| 暫用圖示 | `talents/moonlight_ray.png` |
| **驗收探測**（提案）| 目標身上 0 / 3 / 8 個負面效果各打一次，傷害應線性成長——**並確認有沒有上限** |

## 聯動矩陣

| 來源 | 影響 | 怎麼影響 | 怎麼驗 |
|---|---|---|---|
| 惡眼、三重咒 | 黑月契印 | 每個負面狀態 +傷害 | 鋪 0 vs N 個狀態各打一次 |
| **針偶** | 草藥（[07](07-herbalism.md)）、釜藥（[09](09-cauldron.md)）| **跨兩棵樹**：毒/自然/暗影傷害乘算 | 見 07、09 的矩陣 |
| 針偶 | 黑月契印 | 暗影傷害也吃針偶加成 | 有無標記各打一次黑月 |
| 釜藥・苦湯（[09](09-cauldron.md)）| 黑月契印 | 苦湯的致盲/混亂會增加負面效果計數 | 苦湯後打黑月，比傷害 |
| 惡眼 vs 三重咒 | 互相 | 共用同一個 EFF，可能互相覆蓋 | 上面的驗收探測② |

## 待議

1. **黑月契印的無上限疊層**（禁區第 1 條）。要加上限嗎？加幾個？
2. **惡眼與三重咒共用 EFF 的覆蓋問題**。要拆成兩個 EFF，還是讓 `setEffect` 取較強者？
3. 惡眼／三重咒用 `combatTalentSpellDamage` 算非傷害數值，要不要改 `combatTalentScale`？
