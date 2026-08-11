# 3 數值基準 — 「微幅」到底是多少

← [class-and-talents](README.md)

這份文件存在的理由：**三十幾個天賦如果各憑感覺寫，整個職業的強度就是隨機的。**
設計時照它寫、審核時照它吵、DeepSeek 的 prompt 整份貼它、驗收時照它抽驗。

> 路徑代號：`M` = `vendor/t-engine4/modules/tome/`。
> 下面的分布數字是統計自 `M/data/talents/gifts/*.lua` 與 `M/data/talents/techniques/*.lua`
> 的實際出現次數（2026-08-09 統計），不是印象。

## 第一原則：一律用原版的 scale 函式，不准寫死常數

天賦數值必須隨天賦等級成長，而原版有一套現成的曲線函式。自己寫
`10 + level * 3` 這種線性式子，在 TL1 跟 TL5 兩端都會歪。

| 函式 | 位置 | 用在哪 |
|---|---|---|
| `combatTalentScale(t, low, high)` | `M/mod/class/interface/Combat.lua:1544` | **最常用**。TL1 給 `low`、TL5 給 `high`，中間走平方根曲線 |
| `combatTalentLimit(t, limit, low, high)` | `M/.../Combat.lua:1606` | 有上限的百分比（抗性、減傷、機率）。永遠逼近 `limit` 但不到 |
| `combatTalentWeaponDamage(t, base, max)` | `M/.../Combat.lua:1835` | 武器傷害倍率 |
| `combatTalentMindDamage(t, base, max)` | `M/.../Combat.lua:2152` | 心靈強度系傷害（wild-gift / psionic）|
| `combatTalentSpellDamage(t, base, max)` | `M/.../Combat.lua:1822` | 法術強度系傷害 |
| `combatTalentStatDamage(t, stat, base, max)` | `M/.../Combat.lua:2164` | 依某項屬性的傷害 |
| `combatScale(x, y_low, x_low, y_high, x_high)` | `M/.../Combat.lua:1505` | 不吃天賦等級、吃任意數值的通用縮放 |

**慣例**：把它包成天賦上的具名函式（`getDamage` / `getDuration` / `getPower`），
`action` 與 `info` 都呼叫同一個。這樣描述文字永遠跟實際效果一致——
描述與實作各寫一份數字是本 repo 踩過的坑。

## 強度詞彙表

設計文件裡寫「微幅」「中幅」時，指的是這張表。**寫詞的同時要寫出對應的函式呼叫。**

| 詞 | 百分比類（TL1 → TL5）| 標準寫法 | 原版出現次數 |
|---|---|---|---|
| **微幅** | 3% → 7% | `combatTalentScale(t, 3, 7)` | 16 |
| 微幅（偏高）| 4% → 8% ／ 5% → 9% | `combatTalentScale(t, 4, 8)` | 14 / 12 |
| **中幅** | 5% → 15%，上限 25% | `combatTalentLimit(t, 25, 5, 15)` | 4 |
| 中幅（偏高）| 10% → 30%，上限 50% | `combatTalentLimit(t, 50, 10, 30)` | 2 |
| **大幅** | 20% → 40%，上限 50% | `combatTalentLimit(t, 50, 20, 40)` | 2 |
| **極大** | 25% → 40%，上限 100% | `combatTalentLimit(t, 100, 25, 40)` | 3 |

`combatTalentScale(t, 3, 7)` 是原版最常見的形狀（16 次）——**它就是「微幅」的定義**。
需要別的數字時，優先從這張表挑最接近的，而不是自創一組。

絕對值（護甲、豁免、屬性點）同樣走 `combatTalentScale`，常見區間：
`(t, 2, 4)`、`(t, 2, 6)`、`(t, 5, 20)`、`(t, 2, 10)`。

## 資源預算

### equilibrium（自然平衡，wild-gift）

統計 `M/data/talents/gifts/`：`10` 出現 26 次、`5` 16 次、`20` 11 次、`15` 6 次、`2` 6 次。

| 天賦種類 | equilibrium |
|---|---|
| 填招／低階被動觸發 | 2–5 |
| 一般主動 | 7–10 |
| 召喚（低階）| 3–5 |
| 召喚（高階）| 10–15 |
| 大招／終結技 | 15–20 |

**平衡是會反噬的**：失衡越高，天賦失敗機率越高
（`M/mod/class/Actor.lua` 的 `equilibriumChance`）。所以「一輪戰鬥打光所有技能」
應該讓玩家逼近失衡邊緣，這是這個資源的設計意圖，不要用回復手段抵銷掉。

### stamina / mana

| 資源 | 一般主動 | 強力 | 大招 |
|---|---|---|---|
| stamina | 12–20（15 最常見）| 20–25 | 25–30 |
| mana | 10–30（20 最常見）| 30–40 | 40–50 |

### 冷卻

統計同上：`10` 出現 20 次、`20` 18 次、`15` 12 次、`8` 7 次、`30` 9 次。

| 種類 | 冷卻 |
|---|---|
| 填招、短位移 | 3–6 |
| 一般主動 | 8–12 |
| 強力主動、召喚 | 15–20 |
| 大招、終結技 | 25–30 |
| 持續姿態（sustained）| 不設冷卻，用資源與互斥槽限制 |

## 傷害基準

| 情境 | 寫法 | 說明 |
|---|---|---|
| 普通單擊 | `combatTalentWeaponDamage(t, 1.1, 1.7)` | 一次主手 |
| 稍強單擊 | `combatTalentWeaponDamage(t, 1.3, 2.1)` | 有代價或有條件 |
| 多段的每一段 | `combatTalentWeaponDamage(t, 0.4, 1.0)` | 三段以上時每段壓到 1.0 以下 |
| 大招 | `combatTalentWeaponDamage(t, 2.5, 4.0)` | 長冷卻＋高消耗才配得上 |
| 心靈系小傷 | `combatTalentMindDamage(t, 10, 40)` | 附帶效果為主的技能 |
| 心靈系中傷 | `combatTalentMindDamage(t, 20, 120)` | 主力輸出 |
| 心靈系大傷 | `combatTalentMindDamage(t, 30, 250)` | 大招 |

## 持續時間

| 類型 | 回合 |
|---|---|
| 自身 buff | 5–10 |
| 敵方 debuff | 3–7（要吃豁免）|
| 地面區域 | 4–8 |
| 召喚存活 | 用 `combatScale(self:getTalentLevel(t), 5, 0, 10, 5)`，約 5–10 回合 |

## 對照組：一定要指名

**每個天賦都必須寫出它對照原版哪一個天賦。** 寫不出來代表這個天賦沒有錨，
退回重想。常用對照組：

| 我要做的 | 對照原版 |
|---|---|
| 召喚生物 | `wild-gift/summon-melee`（戰嚎犬、果凍）、`summon-distance` |
| 持續姿態／附體 | `wild-gift/*-drake` 的龍姿、`celestial/chants` |
| 互斥的持續光環 | `celestial/chants`——用 `sustain_slots` 欄位做互斥（`M/mod/class/Actor.lua:6426`）|
| 近戰突進 | `technique/two-handed-assault`、`technique/battle-tactics` |
| 雙持連擊 | `technique/dualweapon-attack`、`technique/duelist` |
| 地面持續區域 | `M/data/talents/gifts/summon-utility.lua` 的 `Jelly Spread`（`game.level.map:addEffect`）|
| 依已知天賦數量給加成 | 沒有現成對照組 → **要在設計文件裡特別標記，並在審核時討論**|

職業整體強度也要指名對照：「這個職業大致等於原版的 X」。
沒有這句話，就沒辦法判斷單個天賦是強是弱。

## 禁區

這幾條在設計階段就擋掉，不要等實作完才發現：

1. **不做無上限疊層。** 疊層一律寫明上限，且上限要出現在 `info` 描述裡。
2. **不做「純粹更好」的被動。** 姿態／附體要有代價（速度、抗性、資源、互斥）。
3. **召喚數量必須吃 `checkMaxSummon`**（`M/data/talents/gifts/gifts.lua:91`），
   不准繞過。原版靠靈巧上限來控召喚流，繞過去等於免費多一倍輸出。
4. **不給 100% 硬控。** 暈眩／定身／繳械一律過豁免，並吃原版的遞減。
5. **不繞過資源的懲罰機制**（失衡的失敗率、法力耗盡）。那是職業手感的一部分。
6. **不寫死常數。** 見第一原則。
