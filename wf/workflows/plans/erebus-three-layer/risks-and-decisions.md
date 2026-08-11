# 依賴、風險與未決問題

← [計畫入口](README.md)

## 1. 依賴

| 依賴 | 現況 | 影響 |
|---|---|---|
| T-Engine 1.7.6 原始碼／封裝 | Windows 有 `vendor/t-engine4-src-1.7.6/` | 可複驗 API；唯讀 |
| FFH2 installer／解包 Assets | finding 指向 Manjaro `/home/lorkhan/Downloads/...`；本 Windows 無 `vendor/ffh` | M1.1 正式重跑前要恢復；不擋 M0 |
| gameplots 結構化抽取 | `C:/code/mine/gameplots/results/Fall_from_Heaven/` 存在 | 供內容事實，不供引擎結論 |
| Xvfb／遊戲本體 | 只在 Manjaro 驗過 | full verify/playtest/save restart 要在那裡跑 |
| 使用者人眼 | `wf/WAIT_USER.md` 已有 open 項 | 只擋 M5.3 後擴產 |

## 2. 主要風險

| 風險 | 級別 | 防線／退路 |
|---|---|---|
| `game.ffh_ai` 未進 Game allowlist，讀檔重置 | **阻斷** | M0 移到 `game.party.ffh`；G0 未過不前進 |
| 固定 persistent skirmish 跨戰鬥污染 | **高** | M0 連打 probe；M3 改 L2 pool |
| 每 instance 一個 dynamic `.teaz` 無安全刪除 | **高** | 固定 zone level-slot pool；不直接 `fs.delete` save |
| temporary shift 無法 L0→L1→L2 巢狀 | **高** | 全走 normal changeLevel + parent token |
| slot 重用殘留 actor/map/token | **高** | `removed/close/nil` 封裝成唯一 eviction API；stale probe |
| 全域 `rng.seed` 污染戰鬥與掉落 | **高** | addon-local PRNG + inline blueprint；G3 |
| L0 projection 被當 canonical，讀檔後幽靈 unit | 高 | 每次進場清除重建；state/projection 數量比對 |
| world AI 直線跨海、重疊、capture 變成 4X | 中 | passability/cost；world director scope；不做玩家管理 UI |
| persistent zone 改圖對舊檔不生效 | 高 | schema/template version；進場 migration 或淘汰重生 |
| L1/L2 pool 讓 save 膨脹 | 高 | 分池 cap、容量 gate、cleared compact record |
| LRU 重生刷獨特獎勵 | 中 | `cleared`／unique claims 永存於 party state |
| source import 無法重現 | 高 | M1 importer + fixture + checksum；不依賴 `/tmp` |
| Black Tower 被誤稱完整 Erebus | 中 | vertical slice 標籤；M5.3 才決定長期地圖 |
| 多 agent 改共用 state/hooks | 高 | 共用檔只給整合者；內容 agent 一 site/template 一目錄 |

## 3. 已定開發預設

以下可直接動工，不必先問：

1. 保留 `tome-fall-from-heaven` 身分與 Black Tower slice。
2. canonical state 放 `game.party.ffh`，schema migration 先做。
3. L1/L2 分 pool，開發 cap 24/96；正式值由 G5 實測。
4. authored site 永久；generated instance 才 LRU。
5. 地圖 layout 初次生成後凍結；AC 只改 ambient／overlay／對白。
6. world AI 是 encounter director，不加玩家建城／科技／外交。
7. 四騎士、法球、宗教、三結局不阻擋三層基礎鏈。

## 4. 尚待使用者決定

| 題目 | 何時才阻擋 | 建議預設 |
|---|---|---|
| M5 後做 9 城、scenario anthology，或程序全 Erebus？ | M5.3 後 | 先完成 Black Tower 9 城 |
| production/capture 的世界模擬是否保留？ | M4.3 調深度前 | 保留極薄 director，不給玩家控制 |
| proxy sprite 可否撐到內容完成？ | 首次實機畫面 gate | 可讀就先用，最後再換 |
| L1/L2 正式 cap 與 map 尺度 | G5 數據＋實機後 | 24/96、現有 34×20 左右 |
| 是否做獨立 campaign？ | 三層 slice 穩定後 | 先從 Eyal 傳送門進入 |
| 是否公開發佈同人內容？ | dist／上架前 | 先只自用；公開時另做授權／署名審查 |

## 5. 技術上已回答、不再反覆問

- **動態 Zone 可行**：`Zone.new(short_name, def)`，Game 可接 Zone object；官方 ambush 也是這樣做
  （`...team!mod/class/GameState.lua:821-869`）。
- **但不選每 instance 一個 persistent dynamic Zone**：引擎只有整角色存檔刪除 API，沒有已證明
  安全的 per-zone delete／cloud 同步流程。
- **`persistent="zone"` 可保存多 level**：引擎用 `memory_levels[lev]`；固定 pool 有原始碼根據。
- **`zone_temporary` 不適合可重訪 LRU**：它在 `_no_save_fields`，不會跟 zone 存檔
  （`...teae!engine/Zone.lua:32,882-889,929-960`）。
- **不靠全域 RNG seed**：沒有 get/restore state API；使用 local PRNG。

## 6. 觸發停工的條件

- G0/G2/G3 任一失敗：停在基礎設計，不產內容。
- 需要直接刪 save 內 `.teaz` 才能讓方案成立：退回 slot pool 設計，不碰 `fs.delete`。
- 需要真桌面輸入：先問使用者；自動化先走 Xvfb。
- 要換 short name、另開 campaign、擴成玩家 4X：屬 scope change，先取得使用者決定。
