# 戰爭圖騰 — `wild-gift/totem-war` ｜狀態：待審

← [薩滿](README.md)｜[數值基準](../../../class-and-talents/03-balance.md)

> 圖騰的**共用實作規格**（`never_move`、`wild_gift_summon_ignore_cap`、身板、上限）
> 在 [README](README.md) 的「機制三」，三棵圖騰樹不重複。

## 樹層級

| 欄位 | 內容 |
|---|---|
| 樹 id | `wild-gift/totem-war` ｜中文名 戰爭圖騰 |
| class / generic | class ｜起手解鎖 true ｜mastery 0.3 |
| 定位 | **進攻型陣地**。插下去就開始輸出或增傷，逼敵人要嘛進來挨打、要嘛先拆圖騰 |
| **原版對照樹** | `wild-gift/summon-utility` 的果凍（不動 + 脈動 AoE，`summon-melee.lua:260`）＋ `cunning/traps` 的固定物 |
| 資源預算 | 三根圖騰各 10–14；爆裂 15 |
| 圖騰旗標 | 三根都帶 `is_shaman_totem = true, totem_school = "war"` |

## 天賦

### 1. 戰吼圖騰 `T_CP_SH_TOTEM_WARCRY` ｜狀態：待審　`起手天賦`

| 欄位 | 內容 |
|---|---|
| 位階 | 1 ｜模式 `activated` ｜射程 5（插在指定空格）|
| 效果 | 插下一根圖騰，半徑 3 內**友方（含召喚物與你自己）物理與自然傷害提高** |
| 數值 | 增傷 **中幅** `combatTalentLimit(t, 25, 8, 18)`%；存活 `combatScale(getTalentLevel(t), 8, 0, 16, 5)` 回合 |
| 光環實作 | 圖騰身上掛一個 `resolvers.talents{ [T_CP_SH_WARCRY_AURA] = level }`，
由圖騰每回合自己施放（照果凍的 `T_JELLY_PBAOE` 形制）|
| 成本／冷卻 | equilibrium 12／15 |
| **原版對照** | `technique/battle-tactics` 的 Battle Cry 光環，但改成可被打掉的固定物 |
| 暫用圖示 | `talents/warshout.png` |
| **驗收探測** | ① 施放後 `probe actors` 出現圖騰、不會移動；② 站在半徑內 vs 外，`probe attack` 傷害應有差；③ **召喚物站進去也要吃到**；④ 圖騰被打掉後加成應立即消失 |

> 使用者意見：換掉，改嘲諷圖騰，給周遭敵軍上debuff，且敵軍優先攻擊

### 2. 血怒圖騰 `T_CP_SH_TOTEM_BLOODRAGE` ｜狀態：待審

| 欄位 | 內容 |
|---|---|
| 位階 | 2 ｜模式 `activated` ｜射程 5 |
| 效果 | 圖騰每回合對半徑 2 內的**敵人**造成自然傷害 |
| 數值 | 每回合傷害 **小傷** `combatTalentMindDamage(t, 10, 40)`；存活同上 |
| 成本／冷卻 | equilibrium 14／18 |
| **原版對照** | 果凍的 `Jelly Spread`（`gifts/summon-melee.lua` 的 `T_JELLY_PBAOE`）——**這是最直接的對照，實作直接照抄形制** |
| 暫用圖示 | `talents/acid_blood.png` |
| **驗收探測** | ① 敵人站在半徑內，`logmirror` 應每回合出現自然傷害；② 友方不應受傷（`reactionToward` 判定）|
>　使用者意見：改成戰意圖騰，給周遭友軍上buff，傷害提升

### 3. 尖刺圖騰 `T_CP_SH_TOTEM_SPIKES` ｜狀態：待審

| 欄位 | 內容 |
|---|---|
| 位階 | 3 ｜模式 `activated` ｜射程 5 |
| 效果 | 圖騰使**相鄰**（半徑 1）的敵人被釘住，且攻擊圖騰的敵人受到反傷 |
| 數值 | 釘住 `combatTalentScale(t, 2, 4, 0.75)` 回合（吃豁免）；反傷 `combatTalentMindDamage(t, 15, 70)` |
| 控制 | `canBe("pin")` + `apply_power = combatMindpower()`，禁區第 4 條 |
| 成本／冷卻 | equilibrium 12／16 |
| 設計意圖 | 這根是**擋路用**的。它的價值不在傷害，在於讓敵人不得不停在你想要的位置 |
| **原版對照** | `cunning/traps` 的固定陷阱 + `wild-gift/earthen-vines` 的釘住系 |
| 暫用圖示 | `talents/thorn_grab.png` |
| **驗收探測** | ① 敵人走到相鄰格應被釘住或出現抵抗訊息；② 敵人攻擊圖騰時應受反傷 |

### 4. 圖騰爆裂 `T_CP_SH_TOTEM_BURST` ｜狀態：待審

| 欄位 | 內容 |
|---|---|
| 位階 | 4 ｜模式 `activated`，`no_energy` ｜射程 0（全場生效）|
| 效果 | **引爆你所有的圖騰**（三個學派都算）：每根對周圍半徑 2 造成自然傷害，然後消失 |
| 數值 | 每根傷害 **中傷** `combatTalentMindDamage(t, 20, 120)`；**剩餘存活回合越多，傷害越高**，加成 `combatTalentScale(t, 2, 5, 0.75)`% / 剩餘回合，**最多計 10 回合** |
| 成本／冷卻 | equilibrium 15／20 |
| `on_pre_use` | 場上沒有圖騰時不可施放（不讓玩家白花冷卻——照既有 [01-runecraft](../01-runecraft.md) 充能爆發的寫法，那個寫得對）|
| **設計張力** | 圖騰是持續收益，爆裂是把持續換成瞬間。**這與精魂的互斥是同一種設計語言**：
薩滿的每個系統都在問「你要慢慢賺還是現在兌現」 |
| **原版對照** | `wild-gift` 的 Detonate（引爆召喚物，`summon-melee.lua` 的 `on_detonate` 就是這個機制的原版介面）。
**可以直接沿用 `wild_gift_detonate` 欄位**，而不是自己寫一套 |
| 暫用圖示 | `talents/detonate.png` |
| **驗收探測** | ① 插三根圖騰後施放，三根都應消失且各造成一次範圍傷害；② 沒有圖騰時應無法施放；③ 剛插的圖騰 vs 快到期的圖騰，傷害應有差 |

## 聯動矩陣

| 來源 | 影響 | 怎麼影響 | 怎麼驗 |
|---|---|---|---|
| 戰吼圖騰 | 精魂召喚物（[01](01-spirit-sky.md)[03](03-spirit-forest.md)[02](02-spirit-sea.md)）| 光環增傷對召喚物同樣生效 | 狼靈站圖騰內外各打一次 |
| 戰吼圖騰 | 薩滿自己所有傷害技 | 同上 | 站圖騰內外各打一次 |
| 血怒／尖刺圖騰 | 鴉魂・啄目（[01](01-spirit-sky.md)）| 造成的 debuff 計入啄目的數量加成 | 釘住後打啄目 |
| **圖騰爆裂** | **三棵圖騰樹全部** | 引爆的是**所有**圖騰，不分學派 | 三個學派各插一根再爆 |
| 根系連結（[09](09-totem-nature.md)）| 本樹三根 | 延長存活時間 → 爆裂傷害更高 | 學前學後爆同一批圖騰 |
| 圖騰上限（3 根）| 本樹 + [08](08-totem-peace.md) + [09](09-totem-nature.md) | **九根圖騰搶三個位置** | 插第 4 根應被擋 |

## 待議

1. **九根圖騰搶三個位置**是這個系統的核心取捨，但也可能讓兩棵圖騰樹的天賦形同虛設
   （玩家只會插最強的三根）。要不要改成「每個學派各有獨立上限」？
2. 圖騰爆裂能引爆**寧和圖騰**（治療圖騰）在感覺上怪怪的。要不要限定只能爆戰爭圖騰？
   我傾向不限——「把治療圖騰炸掉當傷害」是個有趣的抉擇。
3. 爆裂是否該沿用原版的 `wild_gift_detonate` 介面？這是實作決定，但會影響它與原版
   Detonate 天賦的互動（如果玩家用其他方式取得了 Detonate）。
