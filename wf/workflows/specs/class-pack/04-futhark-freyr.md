# 弗雷之族 — `spell/futhark-freyr` ｜狀態：待審

← [class-pack](README.md)｜[數值基準](../../class-and-talents/03-balance.md)

## 本輪變更

> 第 1 輪：從 `data/talents/spells/futhark-freyr/`（5 檔，約 150 行）反寫。

## 樹層級

| 欄位 | 內容 |
|---|---|
| 樹 id | `spell/futhark-freyr` |
| 中文名 | 弗雷之族 |
| class / generic | class |
| 起手解鎖 | true，mastery 0.2 |
| 定位 | 古弗薩克文第一族「顯化」：資源轉換、穿刺、火焰、持續增益 |
| 取材 | Elder Futhark 分三 ættir 各 8 符文，第一族以 Fehu 起首。取其四：ᚠ Fehu／ᚦ Thurisaz／ᚲ Kenaz／ᚹ Wunjo |
| **原版對照樹**（提案）| `spell/fire`（火焰輸出）＋ `spell/arcane`（自身增益）的混合。**本樹定位偏雜**，見待議 |
| 資源預算 | 一輪：圖里薩茲 18 ＋ 肯納茲 22 ＋ 溫優維持 40 上限 ≈ 80 法力 |
| 檔案結構 | `init.lua` 用 `load("/data-class-pack/...")` 串檔。**不可用 `require`**——addon 的 `data/` 掛在私有 `/data-class-pack/`，`package.path` 只有 `/?.lua`。這個 `load` 是 `loadDefinition` 塞進 env 的那個（`E/interface/ActorTalents.lua:40`），原版 `data/talents.lua:300-311` 同款 |

## 天賦

### 1. 菲胡・流轉 `T_RW_FEHU` ｜狀態：待審

| 欄位 | 內容 |
|---|---|
| 位階 | 1 ｜模式 `activated` |
| 效果 | 消耗**全部**充能，每點轉為法力 |
| 數值（現況）| `8 + level*4` 法力/點 ← **A1 寫死**。建議 `combatTalentScale(t, 12, 28, 0.75)` |
| 成本／冷卻 | 無資源消耗／10 |
| **原版對照**（提案）| 沒有直接對照（原版沒有跨資源轉換）。最接近的是 `Arcane Feed`。**需審核強度**：滿充能時一次回多少法力，會不會讓法力管理失去意義 |
| 暫用圖示 | `talents/arcane_feed.png` |
| **驗收探測**（提案）| `incRunecharge(5)` → 記下法力 → 施放 → 法力增加量應為 5 × 每點值；充能歸零；零充能時 `on_pre_use` 回 false |

### 2. 圖里薩茲・巨人之刺 `T_RW_THURISAZ` ｜狀態：待審

| 欄位 | 內容 |
|---|---|
| 位階 | 2 ｜模式 `activated` |
| 效果 | 單體物理彈道 + 嘗試暈眩 |
| 數值 | 傷害 `25 + combatTalentSpellDamage(t, 20, 260)` 符合；暈眩 `2 + floor(level/2)` 回合 ← 寫死但整數合理 |
| 成本／冷卻 | 法力 18／8 |
| 控制 | 有 `canBe("stun")` 與 `apply_power/apply_save` 豁免判定，符合 [03-balance](../../class-and-talents/03-balance.md) 禁區第 4 條 |
| **原版對照**（提案）| `spell/earth` 的 Strike／Eldritch Stone——同為物理彈道 + 控制 |
| 暫用圖示 | `talents/thorn_grab.png` |
| **驗收探測**（提案）| 打一隻怪 → `logmirror` 應出現物理傷害；目標 `hasEffect(EFF_STUNNED)` 為真，或出現「抵抗了暈眩」訊息；`getRunecharge()` +1 |

### 3. 肯納茲・火炬 `T_RW_KENAZ` ｜狀態：待審

| 欄位 | 內容 |
|---|---|
| 位階 | 3 ｜模式 `activated` |
| 效果 | 半徑 2 火焰範圍傷害，自身 6 回合視野加成 |
| 數值 | 傷害 `20 + combatTalentSpellDamage(t, 15, 220)` 符合；視野 `floor(level/2)` ← 整數合理 |
| 成本／冷卻 | 法力 22／9 |
| **原版對照**（提案）| `spell/fire` 的 Flame——同為小範圍火球。差別是附帶視野 |
| 暫用圖示 | `talents/flame.png` |
| **驗收探測**（提案）| 施放後 `hasEffect(EFF_RW_TORCH)`，`probe state` 的 `lite` 應提高；範圍內敵人掉血 |

### 4. 溫優・圓滿 `T_RW_WUNJO` ｜狀態：待審

| 欄位 | 內容 |
|---|---|
| 位階 | 4 ｜模式 **`sustained`** |
| 效果 | 持續期間法術爆擊率與法術強度提高 |
| 數值（現況）| 爆擊 `3 + level*2`%；強度 `4 + level*3` ← **A1 寫死** |
| 數值（建議）| 爆擊 `combatTalentScale(t, 5, 13, 0.75)`；強度 `combatTalentScale(t, 7, 19, 0.75)` |
| 成本／冷卻 | `sustain_mana` 40／20 |
| **問題** | **這是一個沒有代價的持續增益**，違反 [03-balance](../../class-and-talents/03-balance.md) 禁區第 2 條「不做純粹更好的被動」。除了佔 40 點法力上限之外沒有任何取捨 |
| **原版對照**（提案）| `Arcane Might`。原版同類姿態通常有互斥或副作用 |
| 暫用圖示 | `talents/arcane_might.png` |
| **驗收探測**（提案）| 開啟 → `probe state` 法術強度／爆擊上升；**關閉後必須完全歸零**（sustained 的必驗項）|

## 聯動矩陣

| 來源 | 影響 | 怎麼影響 | 怎麼驗 |
|---|---|---|---|
| 菲胡 | 盧恩銘刻・充能爆發 | **搶同一池充能** | 見 [01](01-runecraft.md) 待議 1 |
| 圖里薩茲／肯納茲 | 全系 | 各產 1 充能 | 施放前後 `getRunecharge()` |
| 溫優 | 全部法術 | 法術強度提高＝所有 `combatTalentSpellDamage` 的輸出提高 | 開關姿態各打一次符文箭比傷害 |

## 待議

1. **溫優沒有代價**（見上）。要加互斥、加持續消耗，還是接受？
2. **這棵樹的定位偏雜**：資源轉換 + 物理控制 + 火焰 AoE + 法術增益，四個天賦四個方向。
   取材上說得通（四個符文各有其義），但玩法上它不像一棵樹，像四個獨立技能。
   要不要收斂？
3. 菲胡與充能爆發的搶資源問題（同 [01](01-runecraft.md)）。
