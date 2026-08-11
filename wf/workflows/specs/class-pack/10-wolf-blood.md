# 狼血 — `technique/wolf-blood` ｜狀態：待審

← [class-pack](README.md)｜[數值基準](../../class-and-talents/03-balance.md)

## 本輪變更

> 第 1 輪：從 `data/talents/techniques/wolf-blood.lua`（123 行）反寫。

## 樹層級

| 欄位 | 內容 |
|---|---|
| 樹 id | `technique/wolf-blood` |
| 中文名 | 狼血 |
| class / generic | class（原 spec 寫「通用樹」，**實作是 `generic = false`——不一致**）|
| 定位 | 狼血劍舞者的**體質與持武基礎**：屬性、異常持武、同伴增益、燃血爆發 |
| **原版對照樹**（提案）| `technique/combat-training`（屬性與持武）＋ `technique/bloodthirst`（燃血代價型 buff）|
| 資源預算 | 三個被動零消耗；灰燼狼血 20 體力 + 每回合持續耗損 |
| 數值合規 | 全樹用 `combatTalentScale` / `combatTalentLimit` / `combatTalentPhysicalDamage`，符合基準 |

## 天賦

### 1. 狼血誓約 `T_CP_WOLF_BLOOD_OATH` ｜狀態：待審

| 欄位 | 內容 |
|---|---|
| 位階 | 1 ｜模式 `passive` |
| 效果 | 力量/敏捷/體質 + 物理強度 |
| 數值 | 屬性 `combatTalentScale(t, 1, 5, 0.75)` 三項各給；物理強度 `combatTalentScale(t, 4, 18, 0.75)` |
| 對照基準 | 屬性 1–5 落在絕對值常見帶（`(t, 2, 4)` 一族）；物理強度 4–18 偏高但同族有 `(t, 5, 20)` 先例 |
| **原版對照**（提案）| `technique/combat-training` 的 Combat Accuracy 系被動 |
| 暫用圖示 | `talents/bloodbath.png` |
| **驗收探測**（提案）| `probe state` 學前學後比三項屬性與 `combat_dam` |

### 2. 狼之架勢 `T_CP_WOLF_STANCE` ｜狀態：待審

| 欄位 | 內容 |
|---|---|
| 位階 | 2 ｜模式 `passive` |
| 效果 | 允許主手雙手武器 + 副手匕首，且**不增加累贅度** |
| 實作 | `allow_any_dual_weapons` / `allow_mainhand_2h_in_1h` / `allow_mainhand_2h_in_1h_no_penalty` 三個屬性。**三個都是原版既有屬性，已複驗**：`M/mod/class/Actor.lua:4848-4849, 4967, 4979` |
| **問題** | 這是一個**開關型能力，卻設了 `points = 5`**。第 2–5 點完全沒有回報（`passives` 裡沒有任何隨等級變化的值）。與 [03](03-inscription-lore.md) 的銘文擴容是同一類問題 |
| 建議 | `points = 1`，或第 2–5 點補上與持武相關的成長（例如降低雙手武器在主手的命中懲罰）|
| **原版對照**（提案）| `technique/dualweapon-training` 的 Dual Weapon Training——原版同類是有成長的 |
| 暫用圖示 | `talents/reaving_combat.png` |
| **驗收探測**（提案）| 學前：裝雙手武器後副手應無法裝匕首；學後：應可以，且累贅度不變（`probe state` 比 `encumber`）|

### 3. 獵群記憶 `T_CP_PACK_MEMORY` ｜狀態：待審

| 欄位 | 內容 |
|---|---|
| 位階 | 3 ｜模式 `passive`（實際靠 `callbackOnActBase` 動態開關）|
| 效果 | 半徑 5 內有友方時，物理豁免與體力恢復提高 |
| 數值 | 豁免 `combatTalentScale(t, 8, 28, 0.75)`；體力恢復 `combatTalentScale(t, 0.4, 1.8, 0.75)` |
| **實作風險** | 用 `self.__cp_pack_memory_tv` 存 temporary value id，每回合檢查條件開/關。
**這種手寫的 tmpval 管理有洩漏風險**：如果角色在加成生效中存檔／讀檔，或天賦被遺忘，
`__cp_pack_memory_tv` 可能對不上，造成**永久幽靈加成**或 `removeTemporaryValue` 失敗 |
| 建議 | 驗收時必測「加成生效中存檔讀檔」與「加成生效中遺忘此天賦」兩種情境 |
| **原版對照**（提案）| `technique/battle-tactics` 的條件式被動；`wild-gift` 的同伴光環 |
| 暫用圖示 | `talents/track.png` |
| **驗收探測**（提案）| ① 身邊無友方 → `probe state` 記基準；② 召出／走近一個友方單位 → 下一回合豁免應上升；③ 走開 → 應收回；④ **生效中存檔讀檔，數值不應翻倍**；⑤ **生效中用技藝導師遺忘這棵樹，加成應完全消失** |

### 4. 灰燼狼血 `T_CP_ASHEN_WOLF_BLOOD` ｜狀態：待審

| 欄位 | 內容 |
|---|---|
| 位階 | 4 ｜模式 `activated`，`no_energy` |
| 效果 | 數回合的燃血狀態：每回合失去生命與體力；期間物理強度、速度提高，近戰附帶火焰傷害 |
| 數值 | 持續 `combatTalentScale(t, 5, 8, 0.75)`；生命損 `(t, 4, 10)`；體力損 `(t, 2, 6)`；物理強度 `(t, 8, 25)`；速度 `combatTalentLimit(t, 0.18, 0.05, 0.14)`；火焰 `combatTalentPhysicalDamage(t, 8, 45)` |
| 對照基準 | 持續 5–8 回合在 buff 帶內；速度上限 18% 保守合理；**這是全包裡少數有明確代價的 buff，設計上是對的** |
| 成本／冷卻 | 體力 20／24 |
| **原版對照**（提案）| `technique/bloodthirst` 系／`corruption` 的自傷型強化 |
| 暫用圖示 | `talents/burning_wake.png` |
| **驗收探測**（提案）| 施放後 `hasEffect(EFF_CP_ASHEN_WOLF_BLOOD)`；**每回合生命與體力確實下降**（連看 3 回合）；近戰攻擊 `logmirror` 應出現火焰傷害；效果結束後所有加成歸零 |

## 聯動矩陣

| 來源 | 影響 | 怎麼影響 | 怎麼驗 |
|---|---|---|---|
| **狼之架勢** | **狼劍舞全樹**（[11](11-wolf-dance.md)）| 狼劍舞所有技能的 `on_pre_use` 都要求「主手雙手 + 副手匕首」，沒有架勢就**一個都放不出來** | 不學架勢時嘗試施放狼襲，應被擋下並出現提示 |
| 狼血誓約 | 狼劍舞全樹 | 物理強度提高＝武器傷害提高 | 學前學後打同一目標 |
| 獵群記憶 | 灰燼狼血 | 體力恢復抵銷燃血的體力損耗 | 兩者同時生效時淨體力變化 |
| 灰燼狼血 | 狼劍舞全樹 | 物理強度與速度提高 | 開啟前後各打一次狼襲 |

**狼之架勢是整個 subclass 的門檻**——它不只是一個被動，是狼劍舞能不能用的開關。
這一點在原 spec 有寫，實作也對，但它的 `points = 5` 讓玩家可能誤以為要點滿。

## 待議

1. **狼之架勢的 `points = 5` 但只有第 1 點有用。** 降成 1 點還是補成長？
2. **獵群記憶的手寫 tmpval 管理**有洩漏風險，驗收要特別測存讀檔與遺忘。
3. 原 spec 說這是「通用樹」，實作是 class 樹。哪個對？
   （通用樹＝吃通用點，會讓其他職業也能拿到狼之架勢——那顯然不對，所以我猜實作是對的、spec 寫錯了。）
