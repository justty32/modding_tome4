# 狼劍舞 — `technique/wolf-dance` ｜狀態：待審

← [class-pack](README.md)｜[數值基準](../../class-and-talents/03-balance.md)

## 本輪變更

> 第 1 輪：從 `data/talents/techniques/wolf-dance.lua`（201 行）反寫。

## 樹層級

| 欄位 | 內容 |
|---|---|
| 樹 id | `technique/wolf-dance` |
| 中文名 | 狼劍舞 |
| class / generic | class |
| 定位 | 高機動近戰的節奏樹：短冷卻位移斬 → 前方多段 → 副手墊步 → 爆發窗口 |
| **前置門檻** | 全樹四技的 `on_pre_use` 都要求**主手雙手武器 + 副手匕首**，即需要狼之架勢（[10](10-wolf-blood.md)）|
| **原版對照樹**（提案）| 原 spec 已指名：`technique/dualweapon-attack`、`technique/duelist`、`technique/two-handed-assault`、`technique/battle-tactics` |
| 資源預算 | 狼襲 18 ＋ 撕咬 30 ＋ 狼爪 10 ＝ 58 體力／輪，狂暴期間打折 |
| 數值合規 | 用 `combatTalentWeaponDamage` / `combatTalentScale` / `combatTalentLimit`，符合基準第一原則 |

## 共用機制

檔頭定義了四個 helper，是整棵樹的骨架：

| helper | 作用 |
|---|---|
| `wolfWeapons(self)` | 檢查主手 `twohanded` 且副手 `subtype == "dagger"`，回傳兩把武器 |
| `clawMult` / `consumeClaw` | 讀取並消耗 `EFF_CP_SWIFT_CLAW` 的傷害加成 |
| `frenzyReduction` / `danceCooldown` / `danceStamina` | 讀取 `EFF_CP_WOLF_FRENZY`，把冷卻與體力打折 |
| `stepToward` | 逐格位移，檢查地形 `block_move` 與 `Map.ACTOR`——**不穿越** |

`cooldown` 與 `stamina` 都寫成函式（`function(self, t) return danceCooldown(self, 3) end`），
讓狂暴的減免在取值時生效。這是正確的做法。

## 天賦

### 1. 狼襲 `T_CP_WOLF_STRIKE` ｜狀態：待審

| 欄位 | 內容 |
|---|---|
| 位階 | 1 ｜模式 `activated`，`is_melee` |
| 效果 | 2 格內短突進 + 主手一擊；路徑被擋則失敗 |
| 數值 | `combatTalentWeaponDamage(t, 1.05, 1.35)`，另乘迅疾狼爪加成 |
| 對照基準 | 1.05–1.35 略低於「普通單擊 1.1–1.7」——**合理，因為它附帶位移且冷卻只有 3** |
| 成本／冷卻 | 體力 18／**3**（狂暴時更低）|
| **強度疑點** | 冷卻 3、體力 18 的位移攻擊。原版 Rush 冷卻通常在 10 以上。3 回合冷卻的位移技在近戰職業裡非常強勢 |
| **原版對照**（提案）| `technique/battle-tactics` 的 Rush |
| 暫用圖示 | `talents/rush.png` |
| **驗收探測**（提案）| ① 2 格外目標應無法施放；② 路徑有牆/敵人時應失敗且**不消耗體力**；③ 成功時角色座標應改變且目標掉血 |

### 2. 狼之撕咬 `T_CP_WOLF_BITE` ｜狀態：**需改**（見 README A6）

| 欄位 | 內容 |
|---|---|
| 位階 | 2 ｜模式 `activated`，`is_melee` |
| 效果 | 前進 1 格，對前方 3 格內每個敵人造成**兩段**主手傷害 |
| 數值 | 每段 `combatTalentWeaponDamage(t, 0.75, 1.05)` |
| 成本／冷卻 | 體力 30／7 |
| **平衡紅旗（A6）** | 三個敵人排成一列時 = **6 段 × 1.05 = 6.3 倍武器傷害**。
[03-balance](../../class-and-talents/03-balance.md) 說多段技每段應壓到 1.0 以下、單體大招才配 2.5–4.0 倍 |
| 建議（三選一）| ① 每段降到 `(t, 0.5, 0.8)`；② 只打前 2 格；③ 冷卻拉到 12 以上 |
| **原版對照**（提案）| `technique/two-handed-assault` 的 Death Dance／Fearless Cleave |
| 暫用圖示 | `talents/fearless_cleave.png` |
| **驗收探測**（提案）| 排三隻怪成一列，記錄總傷害；與同等級原版 Fearless Cleave 對照。**這一條就是 A6 的量化依據** |

### 3. 迅疾狼爪 `T_CP_SWIFT_WOLF_CLAW` ｜狀態：待審

| 欄位 | 內容 |
|---|---|
| 位階 | 3 ｜模式 `activated`，`is_melee` |
| 效果 | 副手匕首攻擊相鄰目標兩次，並給自己 1 回合 buff：下一個狼劍舞技能傷害提高 |
| 數值 | 每次 `combatTalentWeaponDamage(t, 0.55, 0.85)`（副手）；buff `combatTalentScale(t, 18, 45, 0.75)`% |
| 對照基準 | 副手 0.55–0.85 合理；buff 18–45% 屬「中幅偏高」，但只有 1 回合且消耗即失效，可接受 |
| 成本／冷卻 | 體力 10／3 |
| 設計 | buff 由 `consumeClaw` 在下一個狼劍舞技能中消耗——**節奏設計的核心**，是這棵樹最好的一個機制 |
| **原版對照**（提案）| `technique/duelist` 的 Dual Strike |
| 暫用圖示 | `talents/dual_strike.png` |
| **驗收探測**（提案）| ① 施放後 `hasEffect(EFF_CP_SWIFT_CLAW)`；② 接著放狼襲，傷害應等於基礎 ×(1+buff)；③ **放完之後 buff 應消失**（`consumeClaw` 有做到）；④ 副手不是匕首時應無法施放 |

### 4. 狼之狂暴 `T_CP_WOLF_FRENZY` ｜狀態：待審

| 欄位 | 內容 |
|---|---|
| 位階 | 4 ｜模式 `activated`，`no_energy` |
| 效果 | 數回合內狼劍舞技能的冷卻與體力消耗降低 |
| 數值 | 持續 `combatTalentScale(t, 4, 7, 0.75)`；減免 `combatTalentLimit(t, 45, 18, 35)`% |
| 對照基準 | 減免有上限 45%，符合基準「大幅」帶且有封頂——**寫得對** |
| 成本／冷卻 | 體力 18／28 |
| **強度疑點** | 狼襲原本冷卻 3，打 35% 折後 `math.max(1, ceil(3*0.65)) = 2`。狂暴期間 7 回合可以放 3–4 次狼襲＋數次狼爪。加上 A6 的撕咬，爆發窗口的總輸出需要實測 |
| **原版對照**（提案）| `technique/battle-tactics` 的 Battle Cry 系／各職業的爆發窗口技 |
| 暫用圖示 | `talents/greater_weapon_focus.png` |
| **驗收探測**（提案）| ① 施放後 `getTalentCooldown(狼襲)` 應下降；② 體力消耗應下降；③ **效果結束後恢復原值**；④ 狂暴 7 回合內把所有技能打滿，記錄總傷害（爆發上限的量化）|

## 聯動矩陣

| 來源 | 影響 | 怎麼影響 | 怎麼驗 |
|---|---|---|---|
| **狼之架勢**（[10](10-wolf-blood.md)）| **本樹全部** | 沒有它一個技能都放不出來 | 不學架勢施放任一技，應被 `on_pre_use` 擋 |
| 迅疾狼爪 | 狼襲、狼之撕咬 | `EFF_CP_SWIFT_CLAW` 提高下一技傷害，並被消耗 | 狼爪→狼襲 vs 直接狼襲 |
| 狼之狂暴 | 本樹全部 | 冷卻與體力打折（`danceCooldown` / `danceStamina`）| 開啟前後比冷卻與消耗 |
| 灰燼狼血（[10](10-wolf-blood.md)）| 本樹全部 | 物理強度與速度提高 | 開啟前後打同一目標 |
| 狼之狂暴 + 灰燼狼血 + 迅疾狼爪 | 狼之撕咬 | **三層疊加的爆發窗口** | 全開時撕咬一次的傷害——這是這個 subclass 的真實上限 |

## 待議

1. **A6：狼之撕咬的 6.3 倍上限。** 三個建議選哪一個？
2. **狼襲冷卻 3 回合**是否過短？（原版同類位移技多在 10 以上）
3. **爆發窗口的總量沒有人算過。** 狂暴 + 灰燼狼血 + 狼爪三層疊加時，
   7 回合能打出多少傷害？這需要 playtest 實測才能判斷，是這個 subclass 最大的未知數。
