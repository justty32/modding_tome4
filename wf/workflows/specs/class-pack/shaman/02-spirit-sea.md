# 海洋精魂 — `wild-gift/spirit-sea` ｜狀態：待審

← [薩滿](README.md)｜[數值基準](../../../class-and-talents/03-balance.md)

## 本輪變更

> 第 2 輪：精魂從三系擴為五系，原「深海精魂」改稱「海洋精魂」，內容不變；
> 附體互斥從三選一變**五選一**。血嗅的流血現在餵給[荒野](04-spirit-waste.md)的虎魂・撲殺。

## 樹層級

| 欄位 | 內容 |
|---|---|
| 樹 id | `wild-gift/spirit-sea` |
| 中文名 | 海洋精魂 |
| class / generic | class ｜起手解鎖 **false**（花類別點）｜mastery 0.3 |
| 定位 | **硬撐、控場、續航**。海系是薩滿的「打不死」路線，也是唯一的平衡回復來源 |
| **原版對照樹** | `wild-gift/cold-drake`（寒冷 + 防禦姿態）＋ `wild-gift/harmony`（平衡回復）|
| 資源預算 | 堅甲 `sustain_equilibrium` 18；血嗅 8；逐流 10；潮歌 18 |
| 精魂欄位 | 四個天賦都帶 `is_spirit = true, spirit_element = "sea"` |
| 取材說明 | 精魂是**靈體**，不是真的動物——鯊與鯨在陸地上召得出來，不需要水域地形 |

## 天賦

### 1. 龜魂・堅甲 `T_CP_SH_TURTLE_SHELL` ｜狀態：待審

| 欄位 | 內容 |
|---|---|
| 位階 | 1 ｜模式 **`sustained`** |
| **互斥** | `sustain_slots = "cp_sh_spirit_form"`——與鷹魂、熊魂、貓魂、蜥魂**五選一** |
| 效果 | 附龜之體：護甲與全抗性提高、物理豁免提高；**代價：移動速度降低** |
| 數值 | 護甲 `combatTalentScale(t, 5, 20, 0.75)`；全抗性 **中幅有上限** `combatTalentLimit(t, 25, 5, 15)`%；物理豁免 `combatTalentScale(t, 8, 25, 0.75)`；**移速 -15%（固定，不隨等級改善）** |
| 代價設計 | 這是五個附體裡少數有**額外**副作用的。理由：全抗性是遊戲裡最強的一類加成，
既有職業包的阿爾吉茲就是因為「全抗性沒代價」被我標為問題（見 [05-futhark-heimdall](../05-futhark-heimdall.md)）。這裡不重蹈 |
| 成本 | `sustain_equilibrium = 18`（五個附體裡最貴）｜冷卻 12 |
| **原版對照** | `wild-gift/cold-drake` 的 Ice Wall／`spell/shield` 系。全抗性封頂 25% 對照基準的「中幅」上限 |
| 暫用圖示 | `talents/turtle.png` |
| **驗收探測** | ① 開啟後 `probe state` 的 `combat_armor`、`resists.all`、`combat_physresist` 上升，**移動速度下降**；② 關閉後全部歸零（含移速）；③ 開任一其他附體 → 堅甲自動關閉 |

### 2. 鯊魂・血嗅 `T_CP_SH_SHARK_SCENT` ｜狀態：待審

| 欄位 | 內容 |
|---|---|
| 位階 | 2 ｜模式 `activated` ｜射程 5 |
| 效果 | 撕咬單體，造成物理傷害並使目標流血；**目標生命低於門檻時傷害大幅提高** |
| 數值 | 傷害 **中傷** `combatTalentMindDamage(t, 20, 120)`；處決加成 **大幅** `combatTalentLimit(t, 50, 20, 40)`%，門檻為目標生命 **35%** 以下（固定）；流血 5 回合 |
| 成本／冷卻 | equilibrium 8／8 |
| **原版對照** | 各職業的處決技（低血加成）。**強度注意**：處決加成 + 撲殺的 DoT 加成可能疊在同一個目標上，見待議 |
| 暫用圖示 | `talents/bloody_butcher.png` |
| **驗收探測** | ① 目標滿血 vs 30% 血各打一次，傷害比值應等於 `1 + 加成`；② 目標應獲得流血效果；③ 門檻邊界（36% vs 34%）行為正確 |

### 3. 獺魂・逐流 `T_CP_SH_OTTER_CURRENT` ｜狀態：待審

| 欄位 | 內容 |
|---|---|
| 位階 | 3 ｜模式 `activated`，`is_summon` |
| 效果 | 召喚一隻**獺靈**：高速、低傷、騷擾型；**它每回合替你回復自然平衡** |
| 召喚物 | `global_speed_base = 1.5`（快）、血量低、傷害低；`on_takehit` 或每回合 `act` 時 `self.summoner:incEquilibrium(-N)` |
| 數值 | 存活 `combatScale(getTalentLevel(t), 5, 0, 10, 5)`；每回合回平衡 `combatTalentScale(t, 0.5, 2.0, 0.75)` |
| 成本／冷卻 | equilibrium 10／16 |
| **實作範本** | 果凍的 `on_takehit` 就是這個形制：`self.summoner:incEquilibrium(-p)`
（`M/data/talents/gifts/summon-melee.lua:271-277`，已複驗）。差別是果凍靠挨打回，獺靈靠存在回 |
| **設計意圖** | 這是薩滿**唯一**的主動平衡回復。它必須是召喚物而不是一個按鈕——
你得先花平衡召它，它才慢慢還你，而且敵人可以打掉它。這樣資源循環才有風險 |
| 上限 | 走 `checkMaxSummon` |
| **原版對照** | `wild-gift/harmony` 的平衡回復被動。**差異**：原版是被動，本技是有風險的召喚物 |
| 暫用圖示 | `talents/jelly.png` |
| **驗收探測** | ① `probe actors` 看得到獺靈；② **連續三回合 `probe state` 的 equilibrium 應遞減**；③ 打掉獺靈後回復停止 |

### 4. 鯨魂・潮歌 `T_CP_SH_WHALE_SONG` ｜狀態：待審

| 欄位 | 內容 |
|---|---|
| 位階 | 4 ｜模式 `activated` ｜以自身為中心，半徑 4 |
| 效果 | 一波潮聲擴散：敵人受寒冷傷害並被緩速，**友方（含召喚物）回復生命** |
| 數值 | 傷害 **大傷** `combatTalentMindDamage(t, 30, 250)`；緩速 **中幅** `combatTalentLimit(t, 50, 20, 35)`%，持續 `combatTalentScale(t, 3, 5, 0.75)`；治療 `combatTalentMindDamage(t, 20, 130)` |
| 成本／冷卻 | equilibrium 18／25 |
| 友方判定 | `self:reactionToward(a) >= 0` 才治療、`< 0` 才傷害——照既有 [09-cauldron](../09-cauldron.md) 沸釜的寫法，那個寫得對 |
| **原版對照** | 沒有單一對照——「AoE 傷害 + AoE 治療」的混合技原版少見。最接近的是 `celestial/star-fury` 的範圍技加上治療。**這一條需要你特別看**：混合技很容易變成「什麼都做一點但都不強」 |
| 暫用圖示 | `talents/tidal_wave.png` |
| **驗收探測** | ① 範圍內敵人掉血且被緩速；② 範圍內召喚物回血；③ **薩滿自己也要回血**（確認 `reactionToward(self)` 的行為）|

## 聯動矩陣

| 來源 | 影響 | 怎麼影響 | 怎麼驗 |
|---|---|---|---|
| **龜魂・堅甲** | **其餘四個附體** | **互斥** | 依序開五個 |
| 獺魂・逐流 | 全職業 | 回平衡＝所有技能的失敗率下降 | 有無獺靈時的 `equilibriumChance` |
| 鯊魂・血嗅的流血 | 虎魂・撲殺（[04](04-spirit-waste.md)）| 流血是撲殺的條件之一 | 先血嗅再撲殺 |
| 鯨魂・潮歌 | 狼靈、梟靈、獺靈 | 治療自己的召喚物 | 召喚物受傷後放潮歌 |
| 龜魂的移速懲罰 | 隼俯衝（[01](01-spirit-sky.md)）、虎魂撲殺（[04](04-spirit-waste.md)）| 位移技不吃移速，但走位變差 | 手感問題，要 playtest |
| 全樹 | [06-spirit-high](06-spirit-high.md) | 計入種類數與總等級 | 學前學後看通靈 |

## 待議

1. **鯨魂・潮歌是混合技**（傷害 + 治療 + 控制三合一）。這種技容易三邊都不強。
   要不要砍掉治療，專心做「傷害 + 緩速」，把治療交給寧和圖騰（[08](08-totem-peace.md)）？
2. **處決加成與 DoT 加成可能疊加**（血嗅打殘 → 撲殺補刀）。要不要限制？
3. 獺靈的回平衡量需要 playtest 才知道對不對——太高會拆掉資源設計，太低則這棵樹沒人點。
