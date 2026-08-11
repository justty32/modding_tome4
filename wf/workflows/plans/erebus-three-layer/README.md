# Fall from Heaven 三層世界實作計畫

← [plans](../README.md)｜[Erebus spec](../../specs/erebus/README.md)｜[FFH import finding](../../investigation/findings/ffh-import/analysis.md)

狀態：**可開始 M0；先修存檔真相，再擴 L1/L2。**

```text
Done when: 現況與缺口有證據、L0/L1/L2 契約與資料流唯一、工作拆到逐檔與逐 probe、
           每個高風險點有 gate／退路，下一隻 agent 可直接從 M0 開工。
```

本計畫只規劃，不含本輪 Lua 實作。世界觀、取材與三結局仍以 Erebus spec 為準；
**實作現況、技術順序與驗收以本計畫為準**，取代 spec 裡「完全未驗」的舊狀態。

## 1. 結論先講

`self_mods/tome-fall-from-heaven/` 已是能載入的 prototype，不另開 `tome-erebus`：

| 已落地 | 證據 | 還不是什麼 |
|---|---|---|
| 84×52 `The Black Tower` L0 worldmap、Eyal 往返 | `data/zones/worldmap/zone.lua`、`data/maps/worldmap.lua` | 不是「全 Erebus／全文明」地圖 |
| 9 城、Lanun 營地資料 | `data/ffh/black-tower-sites.lua:5-33` | 9 城目前共用同一張 city level |
| 可序列化形狀的 world AI table、部隊投影 | `data/ffh/world-{ai,state,rules}.lua`、`worldmap-projection.lua` | table 目前掛在未被 Game 保存的 `game.ffh_ai` |
| world unit → 固定 skirmish → 勝／退回寫 | `worldmap-actors.lua:10-17`、`skirmish.lua:20-58` | 直接跳過 L1 戰場；同一 persistent level 會跨遭遇污染 |

所以真正起點不是重做大地圖，而是：

1. 把 canonical state 移到確實會存的地方，補 migration 與存檔往返測試。
2. 固定三層語意，讓所有入口都帶 instance／parent context。
3. 先驗證小型 level-slot 池的保存、淘汰、重用，再做生成內容。
4. Black Tower 垂直切片全鏈通過後，才決定「完整 Erebus」採哪張／哪種地圖。

## 2. 範圍與預設決策

- **addon 身分**：保留 `tome-fall-from-heaven`、`short_name="fall-from-heaven"`
  （`init.lua:1-5`）；改 short name 會換掛載點與 zone/save key，沒有收益。
- **近期產品**：Black Tower 是三層產線的 vertical slice，不宣稱完整 Erebus。
- **順序**：state gate → L0 正確／可重生 → L1 → L2 → AC／內容量產。
  現有 skirmish 只當 spike，在 L1 完成前不擴內容。
- **不做 4X**：玩家不建城、不研究、不外交。既有 production/capture 只保留為
  world director 的抽象事件來源，不擴成玩家管理介面。
- **不以動態 zone 檔案當 instance**：採固定 zone 的 level slot 池；理由見
  [architecture](architecture.md)。
- **數量先用開發預設**：L1 24 slots、L2 96 slots；實測存檔大小後才能定正式值。

## 3. 文件導航

| 文件 | 回答什麼 |
|---|---|
| [architecture.md](architecture.md) | 三層責任、狀態 ownership、轉場與生成資料流 |
| [milestones-0-2.md](milestones-0-2.md) | state／L0／L1 的逐檔工作與 gate |
| [milestones-3-5.md](milestones-3-5.md) | L2／跨層整合／內容出貨 |
| [verification.md](verification.md) | probe、lint、verify、存檔與人眼驗收矩陣 |
| [risks-and-decisions.md](risks-and-decisions.md) | 依賴、風險、未決問題與開發預設 |
| [session-log.md](session-log.md) | 下一個 session 的唯一 open 狀態 |

## 4. Done 的產品切片

第一個可玩的三層切片只要求一條完整鏈：

```text
Black Tower L0 一格／一支軍團
→ L1 可重訪區域或戰場（看得到地形、勢力、AC 輸入）
→ L2 一場遭遇（可勝、可退、可中途存讀）
→ 結果依序回寫 L1 與 L0，重載後不重複結算
```

另加 Lanun 營地與一座 Sheaim 城作 authored L1 site。這條鏈全綠才開始鋪 9 城；
「全部文明、全部城市、21 法球、三結局」仍是長期內容線，不是這個基礎 plan 的完成條件。

## 5. 可信證據

- Game 存檔只保存 allowlist；現有自訂 `game.ffh_ai` 不在其中：
  `vendor/t-engine4-src-1.7.6/game/engines/te4-1.7.6.teae!engine/Game.lua:123-134`、
  `.../game/modules/tome-1.7.6.team!mod/class/Game.lua:744-748`。
- `persistent="zone"` 以 `memory_levels[lev]` 保存多 level：
  `...teae!engine/Zone.lua:877-903,920-1012`。
- 正常轉場可直接接收 Zone object，不需 temporary shift：
  `...team!mod/class/Game.lua:1157-1178`。
- temporary shift 不能巢狀：`...team!mod/class/Game.lua:1047-1051`。
- Static generator 支援 inline map：`...teae!engine/generator/map/Static.lua:31-48,455-475`。
