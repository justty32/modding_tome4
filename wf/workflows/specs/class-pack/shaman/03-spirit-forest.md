# 森林精魂 — `wild-gift/spirit-forest` ｜狀態：待審

← [薩滿](README.md)｜[數值基準](../../../class-and-talents/03-balance.md)

## 本輪變更

> 第 2 輪：原本的「大地精魂」拆成三棵地面生態樹。本樹保留熊與狼，
> 蛇移去[沙漠](05-spirit-desert.md)、虎移去[荒野](04-spirit-waste.md)，補進蛛與鹿。

## 樹層級

| 欄位 | 內容 |
|---|---|
| 樹 id | `wild-gift/spirit-forest` ｜中文名 森林精魂 |
| class / generic | class ｜**起手解鎖 true** ｜mastery 0.3 |
| 定位 | **群戰與持久**。森林是薩滿的家——生命厚、召喚多、能拖 |
| **原版對照樹** | `wild-gift/summon-melee`（近戰召喚）＋ `wild-gift/*-drake` 的防禦龍姿 |
| 資源預算 | 厚毛 `sustain_equilibrium` 16；織網 8；群嗥 12；林蔭 16 |
| 精魂欄位 | 四個天賦都帶 `is_spirit = true, spirit_element = "forest"` |

## 天賦

### 1. 熊魂・厚毛 `T_CP_SH_BEAR_HIDE` ｜狀態：待審　`起手天賦`

| 欄位 | 內容 |
|---|---|
| 位階 | 1 ｜模式 **`sustained`** ｜**互斥槽** `cp_sh_spirit_form` |
| 效果 | 附熊之體：生命上限提高、受到治療提高、相鄰敵人命中降低（體型威嚇）|
| 數值 | 生命上限 `combatTalentScale(t, 30, 120, 0.75)`；治療加成 **微幅** `combatTalentScale(t, 5, 9)`%；威嚇半徑 2、命中降低 `combatTalentScale(t, 4, 12, 0.75)` |
| 代價 | `sustain_equilibrium = 16`；互斥（五種附體只能開一種）｜冷卻 12 |
| **五種附體的分工** | 熊＝生命池與治療（拖）、龜＝護甲與抗性（硬）、鷹＝命中與視野（準）、貓＝閃避與速度（滑）、蜥＝再生與狀態抵抗（韌）。**五個都是防禦或增益，但吃的機制各不相同** |
| **原版對照** | `wild-gift/cold-drake` 的防禦龍姿 |
| 暫用圖示 | `talents/thick_skin.png` |
| **驗收探測** | ① 開啟後 `probe state` 的 `max_life` 上升，**現在生命值不應超過新上限**；② 關閉後歸零且生命值被夾回；③ 開任一其他附體 → 厚毛應自動關閉 |

**⚠️ 實作注意**：改動 `max_life` 的持續技，關閉時若當前生命高於新上限必須夾回。
這與[技藝導師的遺忘功能](../../../../../self_mods/tome-talent-tutor/)踩過的是同一類問題。

### 2. 蛛魂・織網 `T_CP_SH_SPIDER_WEB` ｜狀態：待審

| 欄位 | 內容 |
|---|---|
| 位階 | 2 ｜模式 `activated` ｜射程 6、半徑 2 |
| 效果 | 在指定範圍鋪一層蛛網：**敵人被釘住**，掙脫後仍持續減速 |
| 數值 | 釘住 `combatTalentScale(t, 2, 4, 0.75)` 回合；減速 `combatTalentLimit(t, 40, 15, 30)`%，持續 `combatTalentScale(t, 3, 5, 0.75)`；網存在 `combatTalentScale(t, 4, 8, 0.75)` 回合 |
| 控制 | `canBe("pin")` + `apply_power = combatMindpower()` + `apply_save = "combatMentalResist"`。禁區第 4 條 |
| 成本／冷卻 | equilibrium 8／12 |
| 實作 | 地面效果用 `game.level.map:addEffect`，範本 `gifts/summon-utility.lua` 的 Jelly Spread |
| **原版對照** | `cunning/traps` 的網陷阱／`wild-gift/earthen-vines` 的釘住系 |
| 暫用圖示 | `talents/spider.png` |
| **驗收探測** | ① 敵人走進網格應被釘住或出現抵抗訊息；② 掙脫後仍應有減速；③ 網到期後應消失；④ 友方不受影響 |

### 3. 狼魂・群嗥 `T_CP_SH_WOLF_HOWL` ｜狀態：待審

| 欄位 | 內容 |
|---|---|
| 位階 | 3 ｜模式 `activated`，`is_summon` |
| 效果 | 召喚 **2 隻狼靈**（近戰）；狼靈彼此相鄰時攻擊力提高（群獵）|
| 召喚物 | 照 `summon-melee.lua` 的 War Hound 形制：`ai_real = "dumb_talented_simple"`、`inc_stats` 吃 `combatMindpower`、`global_speed_base = 1.2` |
| 數值 | 存活 `combatScale(getTalentLevel(t), 5, 0, 10, 5)`；群獵加成 **微幅** `combatTalentScale(t, 5, 9)`%/相鄰狼 |
| 成本／冷卻 | equilibrium 12／18 ｜上限走 `checkMaxSummon` |
| **原版對照** | `wild-gift/summon-melee` 的 War Hound。**差異**：一次兩隻但單隻較弱，且有相鄰加成 |
| 暫用圖示 | `talents/howl.png` |
| **驗收探測** | ① `probe actors` 應出現 2 隻狼靈；② 靈巧只夠 1 隻時的行為（見待議 1）；③ 兩隻相鄰 vs 分開，攻擊力應有差 |

### 4. 鹿魂・林蔭 `T_CP_SH_STAG_GROVE` ｜狀態：待審

| 欄位 | 內容 |
|---|---|
| 位階 | 4 ｜模式 `activated` ｜以自身為中心，半徑 4 |
| 效果 | 林蔭降臨：**友方（含召喚物）**回復生命、獲得數回合的移動速度與**脫離定身／緩速**；
不造成任何傷害 |
| 數值 | 治療 `combatTalentMindDamage(t, 25, 180)`；移速 `combatTalentLimit(t, 40, 15, 30)`%，持續 `combatTalentScale(t, 3, 6, 0.75)` |
| 成本／冷卻 | equilibrium 16／22 |
| **設計意圖** | 五棵生態樹的位階 4 都是大招，但**只有這一個不打人**。
森林樹的定位是「拖」，它的收尾應該是把整隊拉回來繼續拖，而不是再加一份輸出 |
| **原版對照** | `spell/nature` 的 Nature's Touch（治療）＋ 各種脫離控制技。
**強度注意**：群體治療 + 群體解控 + 群體加速是三個效果，單項強度都要壓低 |
| 暫用圖示 | `talents/sudden_growth.png` |
| **驗收探測** | ① 扣血後施放，自己與召喚物都回血；② 身上有定身時施放應被解除；③ 移速上升且數回合後回復；④ **敵人不應受任何影響** |

## 聯動矩陣

| 來源 | 影響 | 怎麼影響 | 怎麼驗 |
|---|---|---|---|
| 蛛魂・織網 | 虎魂・撲殺（[04](04-spirit-waste.md)）、鯊魂・血嗅（[02](02-spirit-sea.md)）| 釘住的目標跑不掉，方便追打 | 網住後追打 |
| 蛛魂的減速 | 鴉魂・啄目（[01](01-spirit-sky.md)）| 減速是負面效果，計入啄目的數量加成 | 網住後打啄目 |
| **熊魂・厚毛** | 其餘四個附體 | **互斥**（五選一）| 依序開五個，只應有一個 active |
| 狼魂・群嗥 | 戰歌（[10](10-war-song.md)）、圖騰（[07](07-totem-war.md)）| 光環對召喚物生效 | 狼站光環內外各打一次 |
| 鹿魂・林蔭 | 狼靈、其他召喚物 | 治療與加速召喚物 | 召喚物受傷後施放 |
| 全樹 | [06-spirit-high](06-spirit-high.md) | 計入種類數與總等級 | 學前學後看通靈 |

## 待議

1. **群嗥在靈巧不足時該怎麼辦**：召不滿就召 1 隻，還是整個失敗？
   我傾向「召得出幾隻算幾隻」，用 `checkMaxSummon` 的第 2、3 回傳值算餘額。
2. **鹿魂・林蔭是三合一**（治療 + 解控 + 加速）。這種技容易三邊都不強，
   或者因為解控太好用而只被當解控按鈕。要不要砍掉其中一項？
3. 熊魂改 `max_life` 需要夾回生命值（見上方實作注意）。要不要改成「傷害減免」避開？
   我傾向保留生命上限——那是熊該有的感覺，夾回只是一行程式。
