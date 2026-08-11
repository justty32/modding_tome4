# 1 設計階段 — 把構想寫成可交付的規格

← [class-and-talents](README.md)

```text
Done when: 每棵樹一份文件，每個天賦都填完必填欄位，且每個天賦都指得出原版對照組
```

設計文件的讀者有三個，缺一不可：**使用者**（要審）、**DeepSeek**（要照著寫 Lua）、
**未來的我**（要照著驗收）。所以它不是心得，是規格：能被反駁、能被照抄、能被抽驗。

## 文件放哪

一個職業一個資料夾，放在 [specs](../specs/README.md) 底下：

```text
wf/workflows/specs/<職業代號>/
├── README.md          職業層級：定位、資源、屬性、樹清單、審核狀態總表
├── 01-<樹名>.md       一棵樹一份
├── 02-<樹名>.md
└── ...
```

只加一棵樹到既有職業時，就在該職業已有的資料夾裡加一份 `NN-<樹名>.md`，
並在 `README.md` 的總表補一列。

## 職業層級（README.md）必填

| 欄位 | 說明 |
|---|---|
| 一句話定位 | 玩起來是什麼感覺。寫不出來代表還沒想清楚 |
| 落點 | 新 addon 還是併進既有 addon；class / subclass 掛在誰底下 |
| 資源 | 用哪個原版資源池，或自訂。自訂要說明為什麼原版的不夠用 |
| 屬性與生命 | `stats` 加點、`life_rating`、起手裝備 |
| 樹清單 | 樹 id、中文名、class/generic、起手解鎖與否、mastery |
| **強度定位** | 這個職業整體對標原版哪一個職業（見 [03-balance](03-balance.md)）|
| **不做** | 明確排除的東西。沒有「不做」的設計文件一定會膨脹 |
| 審核狀態總表 | 每棵樹一列：`待審` / `需改` / `定稿` |

## 樹層級（每份 `NN-<樹名>.md`）必填

| 欄位 | 說明 |
|---|---|
| 樹 id | 例如 `wild-gift/spirit-sea`。**大類前綴必須是原版既有的大類**，否則它會跑進「其他」 |
| 定位 | 這棵樹解決什麼問題、玩家什麼時候會點它 |
| **原版對照樹** | 對標原版哪一棵，以及差在哪。這是整棵樹的數值錨 |
| 天賦 ×4–5 | 見下 |
| **聯動矩陣** | 本樹天賦之間、以及與其他樹之間的互動。每一格都會變成一條驗收項 |
| 資源預算 | 這棵樹一輪戰鬥大概吃掉多少資源，對照 [03-balance](03-balance.md) |

## 天賦層級必填

每個天賦一個小節，八個欄位，**一個都不能空**：

| 欄位 | 說明 |
|---|---|
| 中文名 / `short_name` | `short_name` 必須 ASCII、加職業前綴（見下方命名規則）|
| 位階 | 1–4（`type = {"<樹id>", N}`），決定前置需求 |
| 模式 | `activated` / `sustained` / `passive` |
| 效果 | 白話寫清楚做什麼。含目標型別（單體／錐形／範圍 N）|
| **數值** | 用 [03-balance](03-balance.md) 的詞彙 + 對應的 scale 函式與參數 |
| 成本與冷卻 | 資源消耗、冷卻回合。對照 03 的預算表 |
| **原版對照天賦** | 對標原版哪一個，差在哪、為什麼 |
| **驗收探測** | 怎麼用純文字證明它有效。見下 |

### 「驗收探測」欄位怎麼寫

這一欄是**測試計劃**，在設計階段就寫好，跟設計一起被審核。

> **測試計劃不交給 DeepSeek 寫。** 讓實作者定義自己的及格線是利益衝突——
> 它會寫出「它剛好會過」的標準。實作者只負責實作。

格式：一條指令 + 一個可比對的預期。例如：

```text
probe learn T_CP_SP_BEAR → probe state
預期：max_life 比學之前高，且 talents 裡出現 T_CP_SP_BEAR=1
```

```text
probe attack "large white snake" （在 T_CP_SP_TIGER 生效中）
預期：單次傷害比未生效時高，且 log 出現 [CP] tiger_bonus
```

看不到的內部狀態就在實作裡塞 `print("[CP] ...")`，驗完再拆掉——
這是 [addon-dev](../addon-dev/README.md) 既有的 TEMP-DEBUG 手法。

## 命名與 id 規則

這幾條是硬性的，違反會靜默出錯：

1. **`short_name` 必須顯式指定且為 ASCII。** 不寫的話引擎拿 `name` 生 id，
   中文名會生出非 ASCII 的 `T_...` 常數，之後誰都引用不到。
2. **加職業／addon 前綴**：talent `T_CP_*`、timed effect `EFF_CP_*`。
   撞名會靜默覆蓋，整個遊戲都受影響。
3. **樹 id 的大類前綴用原版既有的**（`wild-gift/` `technique/` `spell/` `cunning/` …）。
   自創大類會讓它在升級畫面歸到「其他」，而且吃不到原版針對該大類的加成。
4. **中文名直接寫在 talent 檔裡**，不走 locale——這是本 repo 既有慣例
   （`self_mods/tome-class-pack/data/locales/zh_hant.lua` 檔頭有說明）。
   只有 birth descriptor 的顯示名要走 locale，tag 是 `"birth descriptor name"`。

## 模板

複製 [templates/TREE.template.md](templates/TREE.template.md) 開始寫。
