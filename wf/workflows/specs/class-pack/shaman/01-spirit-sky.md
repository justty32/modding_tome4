# 天空精魂 — `wild-gift/spirit-sky` ｜狀態：待審

← [薩滿](README.md)｜[數值基準](../../../class-and-talents/03-balance.md)

## 本輪變更

> 第 2 輪：精魂從三系擴為五系，本樹內容不變；附體互斥從三選一變**五選一**。

## 樹層級

| 欄位 | 內容 |
|---|---|
| 樹 id | `wild-gift/spirit-sky` |
| 中文名 | 天空精魂 |
| class / generic | class ｜起手解鎖 true ｜mastery 0.3 |
| 定位 | **精準與單體點殺**。空系不鋪場、不扛傷，負責看得遠、打得準、追得到 |
| **原版對照樹** | `wild-gift/summon-distance`（遠程召喚）＋ `celestial/sun`（致盲光系）的混合。空系的召喚物是遠程騷擾型，不是坦 |
| 資源預算 | 銳目 `sustain_equilibrium` 14；啄目 8；夜狩 10；俯衝 16 |
| 精魂欄位 | 四個天賦都帶 `is_spirit = true, spirit_element = "sky"` |

## 天賦

### 1. 鷹魂・銳目 `T_CP_SH_EAGLE_EYE` ｜狀態：待審

| 欄位 | 內容 |
|---|---|
| 位階 | 1 ｜模式 **`sustained`** |
| **互斥** | `sustain_slots = "cp_sh_spirit_form"`——與熊魂、龜魂、貓魂、蜥魂**五選一** |
| 效果 | 附鷹之體：命中、暴擊率、視野提高，並能看穿潛行 |
| 數值 | 命中 `combatTalentScale(t, 5, 20, 0.75)`；暴擊 **微幅** `combatTalentScale(t, 3, 7)`%；視野 `combatTalentScale(t, 1, 3, 0.75)`（取整）|
| 代價 | `sustain_equilibrium = 14`；**互斥本身就是代價**，不再另加副作用 |
| 冷卻 | 12（關掉再開要等，避免無腦切換姿態）|
| **原版對照** | `wild-gift/*-drake` 的龍姿——同為互斥型自我姿態。數值取其保守端，因為薩滿還有另外四個姿態可換 |
| 暫用圖示 | `talents/heightened_senses.png` |
| **驗收探測** | ① 開啟後 `probe state` 的命中／暴擊／視野上升；② **關閉後必須完全歸零**；③ 開啟任一其他附體 → 銳目應自動關閉（互斥槽的核心驗收）|

### 2. 鴉魂・啄目 `T_CP_SH_RAVEN_PECK` ｜狀態：待審

| 欄位 | 內容 |
|---|---|
| 位階 | 2 ｜模式 `activated` ｜射程 7 |
| 效果 | 單體暗影傷害 + 嘗試致盲；**目標身上每有一個負面效果，傷害提高**（有上限）|
| 數值 | 傷害 **中傷** `combatTalentMindDamage(t, 20, 120)`；每負面效果 `combatTalentScale(t, 8, 15, 0.75)`%，**最多計 4 個**；致盲 `combatTalentScale(t, 2, 4, 0.75)` 回合 |
| 上限說明 | 計數封頂是刻意的——[03-balance](../../../class-and-talents/03-balance.md) 禁區第 1 條，也是既有 [08-hexcraft](../08-hexcraft.md) 黑月契印踩到的坑，不重蹈 |
| 成本／冷卻 | equilibrium 8／8 |
| 控制 | `canBe("blind")` + `apply_power = combatMindpower()` + `apply_save = "combatMentalResist"` |
| **原版對照** | `celestial/sun` 的 Searing Light（光束致盲）。差別：本技是單體、吃 debuff 數量、走暗影而非光明 |
| 暫用圖示 | `talents/moonlight_ray.png` |
| **驗收探測** | ① 目標 0 / 2 / 6 個負面效果各打一次——前兩者傷害應遞增，**第三個不應再增加**（驗上限）；② 致盲生效或出現抵抗訊息 |

### 3. 梟魂・夜狩 `T_CP_SH_OWL_HUNT` ｜狀態：待審

| 欄位 | 內容 |
|---|---|
| 位階 | 3 ｜模式 `activated`，`is_summon` |
| 效果 | 召喚一隻**梟靈**：遠程自然傷害、視野極高、攻擊有機率致盲 |
| 召喚物 | `ai = "summoned"` / `ai_real = "dumb_talented_simple"`；`resolvers.talents{ [T_CP_SH_OWL_SCREECH] = level }`（梟靈自己的遠程技）；血量低、`infravision = 10` |
| 數值 | 存活 `combatScale(getTalentLevel(t), 5, 0, 10, 5)` 回合；梟靈屬性照 `summon-melee.lua` 的 `incStats` 慣例吃 `combatMindpower` |
| 成本／冷卻 | equilibrium 10／15 |
| 上限 | **必須走 `checkMaxSummon`**（`gifts.lua:91`），不設 `ignore_cap`。禁區第 3 條 |
| **原版對照** | `wild-gift/summon-distance` 的 Ritch Flamespitter——同為遠程輸出召喚。**取材差異**：不用蟲（使用者明講不要昆蟲），改用梟 |
| 暫用圖示 | `talents/war_hound.png` |
| **驗收探測** | ① 施放後 `probe actors` 看得到梟靈、陣營友方；② 靈巧不足時 `checkMaxSummon` 應擋下並出提示；③ 存活回合數到了會消失 |

### 4. 隼魂・俯衝 `T_CP_SH_FALCON_DIVE` ｜狀態：待審

| 欄位 | 內容 |
|---|---|
| 位階 | 4 ｜模式 `activated` ｜射程 6 |
| 效果 | 化為隼形俯衝到目標旁，造成高額傷害並擊退。路徑被擋則失敗 |
| 數值 | 傷害 **大傷** `combatTalentMindDamage(t, 30, 250)`；擊退 `combatTalentScale(t, 1, 3, 0.75)` 格 |
| 成本／冷卻 | equilibrium 16／20 |
| 位移規則 | 逐格檢查 `block_move` 與 `Map.ACTOR`，**不穿越**——與既有 [11-wolf-dance](../11-wolf-dance.md) 的 `stepToward` 同一條規矩，實作時直接抽共用 |
| `on_pre_use` | `self:attr("never_move")` 時不可用 |
| **原版對照** | `technique/battle-tactics` 的 Rush（位移攻擊）。冷卻取 20 而非 Rush 的水準——薩滿不該有近戰職業的位移頻率 |
| 暫用圖示 | `talents/rush.png` |
| **驗收探測** | ① 施放後角色座標改變且目標掉血；② 路徑有牆時應失敗且**不消耗 equilibrium**；③ 目標被擊退指定格數 |

## 聯動矩陣

| 來源 | 影響 | 怎麼影響 | 怎麼驗 |
|---|---|---|---|
| 鷹魂・銳目 | 啄目、俯衝 | 命中與暴擊提高 → 傷害提高 | 開關姿態各打一次同目標 |
| **鷹魂・銳目** | **其餘四個附體** | **互斥**：開一個關掉另一個 | 依序開五個，`isTalentActive` 應只有一個為真 |
| 啄目的致盲 | 啄目自己 | 致盲本身是負面效果，第二發吃得到加成 | 連打兩發，第二發應較高 |
| 圖騰的 debuff（[07](07-totem-war.md)）| 啄目 | 增加負面效果計數 | 插戰爭圖騰後打啄目 |
| 全樹 | [06-spirit-high](06-spirit-high.md) | 四個都是 `is_spirit`，計入種類數與總等級 | 學前學後看通靈的加成 |

## 待議

1. **梟靈用不用飛行標記？** 引擎有 `can_fly` 之類的地形互動嗎？這輪沒查。
   若沒有就當一般召喚物，不影響玩法。
2. 隼俯衝與狼血劍舞者的狼襲共用位移邏輯——實作時要不要抽成共用 helper？
   （這是實作決定，不是設計決定，但會影響交給 DeepSeek 的切片方式。）
