# 海姆達爾之族 — `spell/futhark-heimdall` ｜狀態：待審

← [class-pack](README.md)｜[數值基準](../../class-and-talents/03-balance.md)

## 本輪變更

> 第 1 輪：從 `data/talents/spells/futhark-heimdall/`（5 檔，約 163 行）反寫。

## 樹層級

| 欄位 | 內容 |
|---|---|
| 樹 id | `spell/futhark-heimdall` |
| 中文名 | 海姆達爾之族 |
| class / generic | class |
| 起手解鎖 | **false**（要花類別點），mastery 0.2 |
| 定位 | 第二族「試煉」：霜、冰、光。範圍傷害 + 硬控 + 防禦姿態 |
| 取材 | ᚺ Hagalaz 冰雹／ᛁ Isa 冰／ᛉ Algiz 麋鹿角庇護／ᛊ Sowilo 太陽 |
| **原版對照樹**（提案）| `spell/ice`（寒冷 + 冰封）＋ `celestial/sun`（光明 + 致盲）的混合 |
| 資源預算 | 一輪：哈格拉茲 20 ＋ 伊薩 24 ＋ 索維洛 26 ＝ 70 法力，加上阿爾吉茲佔 35 上限 |

## 天賦

### 1. 哈格拉茲・冰雹 `T_RW_HAGALAZ` ｜狀態：待審

| 欄位 | 內容 |
|---|---|
| 位階 | 1 ｜模式 `activated` |
| 效果 | 半徑 2 寒冷範圍傷害 |
| 數值 | `22 + combatTalentSpellDamage(t, 18, 240)` 符合基準 |
| 成本／冷卻 | 法力 20／8 |
| **原版對照**（提案）| `spell/ice` 的 Ice Storm——同為寒冷 AoE。**差異待補**：本技除了產 1 充能之外與原版幾乎相同，需要一個區別點 |
| 暫用圖示 | `talents/ice_storm.png` |
| **驗收探測**（提案）| 對一群怪施放，`logmirror` 出現多筆寒冷傷害；`getRunecharge()` +1 |

### 2. 伊薩・冰封 `T_RW_ISA` ｜狀態：待審

| 欄位 | 內容 |
|---|---|
| 位階 | 2 ｜模式 `activated` |
| 效果 | 將單體冰封（`DamageType.FREEZE`），冰塊有生命值 |
| 數值 | 持續 `3 + floor(level/2)` 回合；冰塊生命 `50 + combatTalentSpellDamage(t, 20, 200)` |
| 成本／冷卻 | 法力 24／12 |
| **控制強度問題** | `FREEZE` 是硬控，且**這裡沒有 `canBe` / 豁免判定**——與圖里薩茲的暈眩處理方式不一致。原版 FREEZE 的豁免規則要複驗 |
| **原版對照**（提案）| `spell/ice` 的 Freeze |
| 暫用圖示 | `talents/freeze.png` |
| **驗收探測**（提案）| 目標應獲得冰封效果且無法行動；打破冰塊所需傷害約等於 `getHP`；**要驗高階怪是否吃得下這個控**（禁區第 4 條）|

### 3. 阿爾吉茲・庇護 `T_RW_ALGIZ` ｜狀態：待審

| 欄位 | 內容 |
|---|---|
| 位階 | 3 ｜模式 **`sustained`** |
| 效果 | 全抗性 + 護甲 |
| 數值（現況）| 抗性 `4 + level*3`%；護甲 `3 + level*2` ← **A1 寫死** |
| 數值（建議）| 抗性 `combatTalentLimit(t, 25, 7, 16)`（全抗性應該有上限，見基準的中幅列）；護甲 `combatTalentScale(t, 5, 13, 0.75)` |
| 成本／冷卻 | `sustain_mana` 35／20 |
| **問題** | 同溫優——**沒有代價的持續增益**。而且「全抗性」是遊戲裡最強的一類加成，滿級 19% 全抗需要嚴格審視 |
| **原版對照**（提案）| `Arcane Shield`／`spell/shield` 系。原版全抗性通常綁在短時效或有明顯副作用的技能上 |
| 暫用圖示 | `talents/arcane_shield.png` |
| **驗收探測**（提案）| 開啟前後 `probe state` 比對 `resists.all` 與 `combat_armor`；**關閉後必須完全歸零** |

### 4. 索維洛・勝利之光 `T_RW_SOWILO` ｜狀態：待審

| 欄位 | 內容 |
|---|---|
| 位階 | 4 ｜模式 `activated` |
| 效果 | 光束貫穿，光明傷害 + 致盲 |
| 數值 | 傷害 `28 + combatTalentSpellDamage(t, 20, 280)`；致盲 `2 + floor(level/2)` 回合 |
| 成本／冷卻 | 法力 26／10 |
| 控制 | 有 `canBe("blind")` + 豁免，符合禁區第 4 條 |
| **原版對照**（提案）| `celestial/sun` 的 Searing Light——同為光明光束 + 致盲 |
| 暫用圖示 | `talents/searing_light.png` |
| **驗收探測**（提案）| 排成一列的多個目標應全部受傷（驗證 beam 真的貫穿）；致盲生效或出現抵抗訊息 |

## 聯動矩陣

| 來源 | 影響 | 怎麼影響 | 怎麼驗 |
|---|---|---|---|
| 本樹四技 | 充能池 | 哈／伊／索各產 1 充能，餵給充能爆發與提爾之族 | 各施放一次數充能 |
| 阿爾吉茲 | 盧恩銘刻・護印（已移除）| 檔案註解說護印因與本技重疊而被砍 | 設計決策，已定案 |
| 阿爾吉茲 + 溫優 | 同時開啟 | 兩個 sustained 各佔法力上限 35 + 40 = 75 | 兩個都開，看法力上限剩多少、還打不打得動 |

## 待議

1. **兩個 sustained 同時開啟**會佔掉 75 點法力上限。這是設計的取捨機制（想要就得付上限），
   還是會讓 Runewright 前期完全打不動？需要 playtest 才知道。
2. **伊薩的硬控沒有豁免判定**，與同包其他控制技不一致。要統一嗎？
3. 哈格拉茲與原版 Ice Storm 幾乎相同，缺乏區別點。
