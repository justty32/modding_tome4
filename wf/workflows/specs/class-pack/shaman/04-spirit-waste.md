# 荒野精魂 — `wild-gift/spirit-waste` ｜狀態：待審

← [薩滿](README.md)｜[數值基準](../../../class-and-talents/03-balance.md)

## 本輪變更

> 第 2 輪：新樹。虎從原本的大地精魂移過來，補進貓、野牛、象。

## 樹層級

| 欄位 | 內容 |
|---|---|
| 樹 id | `wild-gift/spirit-waste` ｜中文名 荒野精魂 |
| class / generic | class ｜**起手鎖住**（花類別點）｜mastery 0.3 |
| 定位 | **速度與爆發**。荒野是開闊地——先手、衝進去、打完就走。它是五棵生態樹裡最脆也最痛的 |
| **原版對照樹** | `technique/battle-tactics`（位移與爆發）＋ `wild-gift/summon-melee`（衝撞型召喚）|
| 資源預算 | 輕步 `sustain_equilibrium` 12；撲殺 15；奔踏 12；震地 18 |
| 精魂欄位 | 四個天賦都帶 `is_spirit = true, spirit_element = "waste"` |

## 天賦

### 1. 貓魂・輕步 `T_CP_SH_CAT_STEP` ｜狀態：待審

| 欄位 | 內容 |
|---|---|
| 位階 | 1 ｜模式 **`sustained`** ｜**互斥槽** `cp_sh_spirit_form` |
| 效果 | 附貓之體：閃避與暴擊率提高、移動速度提高、落地無聲（潛行偵測抗性）；
**代價：受到的傷害提高** |
| 數值 | 閃避 `combatTalentScale(t, 5, 20, 0.75)`；暴擊 **微幅** `combatTalentScale(t, 3, 7)`%；
移速 `combatTalentLimit(t, 25, 8, 18)`%；**受傷 +8%（固定，不隨等級減輕）** |
| 代價設計 | 五種附體裡唯一有**額外**代價的攻擊型姿態。固定 +8% 受傷不隨等級改善——
代價會隨等級消失就不叫代價（[03-balance](../../../class-and-talents/03-balance.md) 禁區第 2 條）|
| 成本 | `sustain_equilibrium = 12`（五種裡最便宜）｜冷卻 12 |
| **原版對照** | `cunning/survival` 的閃避系被動 ＋ 各職業的「增傷減防」姿態 |
| 暫用圖示 | `talents/evasion.png` |
| **驗收探測** | ① 開啟後閃避／暴擊／移速上升，**受到的傷害也要上升**（挨一下比對）；② 關閉後全部歸零；③ 開任一其他附體 → 輕步自動關閉 |

### 2. 虎魂・撲殺 `T_CP_SH_TIGER_POUNCE` ｜狀態：待審

| 欄位 | 內容 |
|---|---|
| 位階 | 2 ｜模式 `activated` ｜射程 4 |
| 效果 | 撲向目標造成高額物理傷害；**目標若中毒、流血或被釘住，傷害額外提高** |
| 數值 | 傷害 **中傷** `combatTalentMindDamage(t, 20, 120)`（走 `DamageType.PHYSICAL`）；
條件加成 **中幅** `combatTalentLimit(t, 50, 20, 40)`% |
| 成本／冷卻 | equilibrium 15／14 |
| 位移 | 逐格檢查 `block_move` 與 `Map.ACTOR`，**不穿越**；`never_move` 時不可用。
與隼俯衝（[01](01-spirit-sky.md)）同一套規則，實作抽共用 helper |
| **條件來源跨三棵樹** | 中毒←沙漠（[05](05-spirit-desert.md)）、流血←海洋（[02](02-spirit-sea.md)）、釘住←森林（[03](03-spirit-forest.md)）。
**這是刻意的**：荒野樹單獨吃不到自己的加成，它需要別的生態當前置。
生態樹之間要有理由互相搭配，否則五棵樹就只是五個平行選項 |
| **原版對照** | `technique/two-handed-assault` 系的條件加成單擊 |
| 暫用圖示 | `talents/eye_of_the_tiger.png` |
| **驗收探測** | ① 目標無狀態 vs 有中毒各打一次，比值應等於 `1 + 加成`；② 三種條件應各自都能觸發；③ **三種同時存在時不應疊三次**（只算一次，要驗） |

### 3. 野牛魂・奔踏 `T_CP_SH_BISON_STAMPEDE` ｜狀態：待審

| 欄位 | 內容 |
|---|---|
| 位階 | 3 ｜模式 `activated`，`is_summon` |
| 效果 | 召喚一頭**野牛靈**：血厚、會主動衝撞敵人並擊退，是這個職業唯一的坦型召喚 |
| 召喚物 | `resolvers.talents{ [T_CP_SH_BISON_CHARGE] = level }` 讓它自己會衝撞（照果凍帶 `T_JELLY_PBAOE` 的形制）；`life_rating` 高、傷害中等 |
| 數值 | 存活 `combatScale(getTalentLevel(t), 5, 0, 10, 5)`；衝撞擊退 `combatTalentScale(t, 1, 3, 0.75)` 格 |
| 成本／冷卻 | equilibrium 12／18 ｜上限走 `checkMaxSummon` |
| **設計意圖** | 薩滿的召喚目前是梟（遠程）、獺（補資源）、狼（群攻）、沙蛇（毒），**沒有一個能擋在前面**。
野牛補這個位置，也讓荒野這棵「脆」的樹有一個能替你挨打的東西 |
| **原版對照** | `wild-gift/summon-melee` 的 Minotaur（高血量近戰召喚）|
| 暫用圖示 | `talents/wild_summon.png` |
| **驗收探測** | ① `probe actors` 出現野牛靈且血量明顯高於狼靈；② 它會主動接近並擊退敵人；③ 存活回合到期消失 |

### 4. 象魂・震地 `T_CP_SH_ELEPHANT_QUAKE` ｜狀態：待審

| 欄位 | 內容 |
|---|---|
| 位階 | 4 ｜模式 `activated` ｜以自身為中心，半徑 3 |
| 效果 | 重踏地面：範圍內敵人受物理傷害、被擊退並**嘗試暈眩**；地面短暫變成難行地形 |
| 數值 | 傷害 **大傷** `combatTalentMindDamage(t, 30, 250)`；擊退 `combatTalentScale(t, 1, 3, 0.75)` 格；
暈眩 `combatTalentScale(t, 2, 3, 0.75)` 回合；難行地形持續 `combatTalentScale(t, 3, 5, 0.75)` 回合 |
| 控制 | `canBe("stun")` + `apply_power = combatMindpower()` + `apply_save = "combatMentalResist"` |
| 成本／冷卻 | equilibrium 18／25 |
| **原版對照** | `wild-gift/earthen-power` 的震地系／`technique` 的範圍擊退技 |
| 暫用圖示 | `talents/quake.png` |
| **驗收探測** | ① 範圍內敵人掉血、被推開指定格數；② 暈眩生效或出現抵抗訊息；③ 難行地形讓敵人移動變慢且會到期消失；④ **友方與召喚物不應被擊退** |

## 聯動矩陣

| 來源 | 影響 | 怎麼影響 | 怎麼驗 |
|---|---|---|---|
| 沙漠的毒（[05](05-spirit-desert.md)）、海洋的流血（[02](02-spirit-sea.md)）、森林的釘住（[03](03-spirit-forest.md)）| **虎魂・撲殺** | 三種條件都能觸發撲殺的加成 | 三種各驗一次，並驗不疊加 |
| 貓魂・輕步 | 撲殺、震地 | 暴擊率提高 → 兩個輸出技都變強；但受傷提高 | 開關姿態各打一次、各挨一次 |
| 象魂・震地的暈眩 | 鴉魂・啄目（[01](01-spirit-sky.md)）| 暈眩是負面效果，計入啄目加成 | 震完打啄目 |
| 象魂的擊退 | 蛛魂・織網（[03](03-spirit-forest.md)）| 把敵人推進網裡 | 先鋪網再震地 |
| 野牛靈 | 治癒圖騰（[08](08-totem-peace.md)）| 坦型召喚配持續治療 | 野牛站圖騰內外的存活時間 |
| **貓魂・輕步** | 其餘四個附體 | **互斥** | 依序開五個 |
| 全樹 | [06-spirit-high](06-spirit-high.md) | 計入種類數與總等級 | 學前學後看通靈 |

## 待議

1. **貓魂的 +8% 受傷**與這棵樹「脆」的定位疊在一起，可能讓荒野流前期非常難活。
   要不要改成「降低護甲」這種比較溫和的代價？
2. **虎魂的三種條件應該疊加還是取一次？** 我寫的是取一次（只要滿足任一條件就給滿額加成）。
   疊加會讓它在後期爆炸，但取一次又讓「毒 + 流血」的組合沒有額外回報。
3. 這棵樹是**鎖住的**，而它的核心天賦（撲殺）又依賴別棵樹提供狀態。
   對只解鎖了荒野一棵的玩家來說，撲殺會長期吃不到加成——這樣設計對嗎？
