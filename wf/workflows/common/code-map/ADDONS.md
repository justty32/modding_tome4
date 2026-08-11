# ADDONS — `self_mods/` 程式碼導航

← [CODE_MAP](CODE_MAP.md)

只列維護時需要先找到的入口與接縫；完整檔案清單以程式碼為準。`build/`、`dist/` 是產物，
不列為原始碼。Orario 與 Fall from Heaven 另有大型規格，本頁只標入口。

## 角色與成長系統

### `tome-runewright`

| 路徑 | 職責 |
|---|---|
| `hooks/load.lua` | 唯一載入入口：純函數庫 → pool/resource/effects → 六樹 → birth；selfcheck |
| `data/lib/resonance*.lua` | 共鳴定義、比對、預測與差分；RuneBoard 也依賴這個純函數界面 |
| `data/talents/spells/` | 核心三樹與 Freyr／Heimdall／Tyr 三族；拆目錄者由各自 `init.lua` 串接 |
| `data/birth/classes/mage.lua` | Mage 子職業、起始天賦／裝備與白名單 |
| `superload/mod/class/Actor.lua` | 攔銘文使用累積充能、同步共鳴暫存值 |
| `overload/mod/dialogs/RunewrightRuneBoard.lua` | 符文盤；顯示槽位、候選銘文與共鳴差分 |

### `tome-witch`

| 路徑 | 職責 |
|---|---|
| `hooks/load.lua` | 先載技能樹再載全新 class，並做逐樹 selfcheck |
| `data/talents/spell/` | 女巫各四技樹；主題是草藥、魔藥與詛咒森林 |
| `data/birth/classes/witch.lua` | `type="class"` + subclass + 三世界 class 白名單的完整範本 |
| `data/locales/zh_hant.lua` | birth descriptor 顯示名；一般中文天賦直接寫在定義裡 |

### `tome-magecraft`

| 路徑 | 職責 |
|---|---|
| `data/lib/schema.lua` | 可存檔資料契約、合法属性／系統／節數 |
| `data/lib/formula.lua` | 組成術式與過熱的純函數；UI、施放、selfcheck 共用 |
| `data/lib/state.lua` | actor migration、回路揭露、Od refill、刻印與 pending cast 清理 |
| `data/lib/caster.lua` | targeting、扣款、詠唱、解析、中斷、heat/control；不複製公式 |
| `data/talents/{pool,magecraft}.lua` | 隱藏生命週期回呼 + 8 個靜態泛用槽（初始開 3） |
| `overload/mod/dialogs/Magecraft*.lua` | 回路狀態與配方改寫；取消零副作用 |
| `hooks/load.lua` | 載入順序、birth 垂直切片 bootstrap、Escape 選單與 selfcheck |

### `tome-organic`

| 路徑 | 職責 |
|---|---|
| `data/catalog/herbalism.lua` | 九節點資料列：seed、free/point、guide/mystery 與三種成長來源 |
| `data/lib/organic.lua` | schema migration、孤兒清理、grow/growNext 與 practice 計數；存檔只留純值 |
| `data/talents/organic/herbalism.lua` | 把 catalog 靜態註冊為獨立 generic 樹，顯示由 `__show_special_talents` 控制 |
| `data/general/objects/organic-potions.lua` | brew 來源；每瓶只長出下一個 seeds 已滿足的節點 |
| `superload/mod/class/Actor.lua` | 最小 `postUseTalent` 接縫，只記成功使用的自然／治療天賦 |
| `hooks/load.lua` | 新舊角色 bootstrap、導師選單、物品注入與完整 selfcheck |

## 通用功能 addon

| Addon | 入口／高風險檔 | 職責 |
|---|---|---|
| `tome-camp` | `hooks/load.lua`、`data/talents/spells/camp/`、`data/zones/base/` | 私人持久營地、回程、建造、儲物箱；移物失敗不可遺失資料 |
| `tome-companions` | `data/talents/spells/companionship.lua`、`superload/mod/class/Actor.lua` | 招募、隨主人升級；主人傷害免疫只包 `onTakeHit` |
| `tome-crafting` | `data/lib/brewing.lua`、`data/ingredients/`、`BrewingDialog.lua`、`data/talents/spells/crafting.lua` | 全職業附魔／煉製與釀造；材料銀行、六配方、圖紙/UI，材料與產物操作必須具 rollback |
| `tome-relics` | `hooks/load.lua`、`data/general/objects/` | artifact 與 armor/weapon ego 載入掉落池 |
| `tome-talent-tutor` | `hooks/load.lua`、`data/lib/tutor_lib.lua`、`data/chats/tutor.lua` | 大地圖導師與動態技能樹清單；chat 結尾必須 return |

## 地圖與內容 addon

| Addon | 入口／高風險檔 | 職責 |
|---|---|---|
| `tome-runeisles` | `hooks/load.lua`、`data/zones/worldmap/`、`data/quests/rune-isles.lua` | 第二張大地圖、城鎮／石環／墓穴、入口與回程、任務／lore |
| `tome-witchwood` | `CONTRACT.md`、`hooks/load.lua`、`data/zones/witchwood/` | 女巫森林、任務 NPC 安全放置、入口 overlay；美術在 `overload/data/gfx/` |
| `tome-orario` | `hooks/load.lua` | Eyal 入口、hub、巴別塔、商店與眷族；詳細設計見 specs |
| `tome-fall-from-heaven` | `hooks/load.lua` | 三層 FFH 原型；詳細調查／規格見 ffh-import 與 erebus |

## 測試與框架 addon

| Addon | 入口／高風險檔 | 職責 |
|---|---|---|
| `tome-autobirth` | `superload/mod/dialogs/Birther.lua` | 只供無頭測試：讀 autobirth 規格並程式化建角 |
| `tome-director` | `data/lib/director*.lua`、`superload/mod/class/{Game,Player}.lua` | timer 驅動演出、存讀檔復原、跳過與控制鎖；場景在 `data/scenes/` |
