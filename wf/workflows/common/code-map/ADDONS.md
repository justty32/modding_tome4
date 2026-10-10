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

正式流程：冒險取得資格 → 學院付費開通 → 有效施術／擊殺與材料研究 →
擴充刻印、元素、系統及從者契約。下列為機制入口，不是出生自動開通的 demo。

| 路徑 | 職責 |
|---|---|
| `data/lib/schema.lua` | 可存檔資料契約、六元素／六系統／四節／三種起源與合法配方 |
| `data/lib/formula.lua` | 21 配方、詠唱／過熱、親和／起源／控制／禮裝公式；UI、施放、selfcheck 共用 |
| `data/lib/state.lua` | migration、先天回路、Od 擴容與供給扣除、唯讀 profile、安全付回合重刻 |
| `data/lib/caster.lua` | 選點驗證、扣款、固定格詠唱、實際命中投射、中斷、過熱與休息 |
| `data/lib/visuals.lua` | 元素粒子／音效入口；區分角色光環與地面 loop，removeGround 冪等清理 |
| `overload/data/gfx/particles/magecraft_{seal,sparks,trace}.lua` | 原生粒子定義；使用注入 tile_w／tile_h，有限 burst 與受管理 loop |
| `data/lib/resolver.lua` | 附加效果、治療／淨化／轉移、固定範圍結界與有效支援研究 |
| `data/lib/progression.lua` | 正式開通、研究條件／付費解鎖、材料庫、探索／有效配方 ledger；recordDeath 以死者旗標＋持久序號記擊殺 |
| `data/lib/summoning.lua` | Party 從者、限時使魔、Od 供給、契約／令咒／寶具補給、讀檔 rebind |
| `data/talents/{pool,magecraft}.lua` | 生命週期回呼與 8 個靜態刻印槽；研究決定可用容量 |
| `data/talents/{servants,enemies}.lua` | 七職主動技／寶具、反詠唱／封聲／預警燃爆／吸脈敵技 |
| `data/timed_effects.lua` | 詠唱生命週期、元素狀態、強化與結界效果定義；視聽裝飾交 effect_visuals |
| `data/lib/effect_visuals.lua` | 狀態圖示／粒子 wrapper；activate、deactivate、on_die 配對管理 |
| `data/general/npcs/{magecraft,servants}.lua` | 學院功能 NPC／地脈敵人定義、七職契約資料 |
| `data/general/objects/magecraft.lua`、`data/stores/supplies.lua` | 禮裝、Od 寶石、研究材料掉落與補給商店 |
| `data/chats/{mentor,researcher,supplier,contractor}.lua` | 導師開通、研究、商店與契約的玩家入口 |
| `data/zones/{academy,leyline}/`、`data/maps/` | 學院與地脈功能區域、靜態配置、敵人／物件清單 |
| `hooks/parts/world.lua`、`data/zones/wilderness-add/grids.lua` | Eyal 入口注入與舊地圖補入口、冒險資格記錄 |
| `superload/mod/class/Actor.lua` | 真正死亡後記研究擊殺，清理固定結界地面粒子 |
| `superload/mod/class/Game.lua` | 離開舊層前清理預警／結界 loop 與附身效果，flush 移除 queue |
| `overload/mod/dialogs/Magecraft*.lua` | 回路／刻印／研究／契約介面，配方預覽與付費操作 |
| `hooks/load.lua` | 載入順序、出生／換圖 migration、結界清理、Escape 入口與 selfcheck 派發 |
| `hooks/parts/selfcheck.lua` | 載入自檢的 mock、條件與輸出，維持原 selfcheck 行為 |
| `README.md` | 正式玩法入口、功能範圍及驗證指令；通過紀錄以當次輸出為準 |
| `../../tools/tests/magecraft.lua` | 純資料 regression：公式、migration、供給、冪等、研究與輸入不變 |
| `../../tools/probes/magecraft_{selftest,save,ui,edges,rest}.lua` | 引擎技能／ZIP 存讀／介面／投射回呼／真 Player 休息驗證 |
| `../../tools/probes/magecraft_{mechanics,progression,contracts,contract_load,world,content_selftest}.lua` | 擴充機制、正式成長、契約／讀檔、區域入口與敵人／物件驗證 |
| `../../tools/probes/magecraft_{game_load,game_save,game_check}.lua` | 完整 Game ZIP 儲存、同 OS 程序內重載啟動及 13 項狀態／操作檢查 |
| `../../tools/probes/magecraft_game_restart.lua` | OS 冷重啟讀檔後 13 項檢查；與同程序重載分開驗證 |
| `../../tools/probes/magecraft_residue.lua` | 移動／離開視野／到期／死亡／換圖粒子殘留回歸，24 項斷言 |
| `../../tools/probes/magecraft_kills.lua` | 真 Actor 死亡歸屬、復活／重複死亡與持久序號記帳驗證 |
| `../../tools/probes/magecraft_{visuals,effect_visuals}.lua` | 新視聽層的粒子／狀態清理探測；舊機制 PASS 不代表視聽驗收；網頁視覺已接受，實玩聽感／手感另待確認 |
| `../../tools/probes/magecraft_suite.lua` | 已複製至 scratch addon 的測試短入口；可用名稱以檔內白名單為準 |

引擎證據與驗收邊界見 [施術／成長／召喚接縫](../../../../docs/knowledge/magecraft-state-machine.md)。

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
