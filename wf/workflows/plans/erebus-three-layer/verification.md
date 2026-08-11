# 驗收與測試矩陣

← [計畫入口](README.md)

## 1. 每輪固定順序

```bash
tools/lint.sh tome-fall-from-heaven
tools/verify.sh tome-fall-from-heaven
TOME_PLAYTEST_STATE=/tmp/ffh-3layer tools/playtest.sh start tome-fall-from-heaven --cheat --birth default
# probe ...
TOME_PLAYTEST_STATE=/tmp/ffh-3layer tools/playtest.sh stop
```

平行 agent 必各用不同 `TOME_PLAYTEST_STATE`。AI 只讀 probe 純文字；shot 只交使用者。
Windows 未複驗，full integration 在有 Xvfb 的 Manjaro 跑。

## 2. 必備 probes

| probe | 最少輸出欄 | 擋哪種 bug |
|---|---|---|
| `ffh_state` | schema, ac, turn, cities, units, L1/L2 counts | state 重置／migration 漏欄 |
| `ffh_state_migrate` | old, new, second_pass, verdict | migration 不冪等 |
| `ffh_site_route ID` | id, owner, world, slot, return | 9 城共用 context／回錯格 |
| `ffh_region KEY` | key, slot, seed, terrain, civ, city, ac, hash, exits | 生成輸入與 instance 混線 |
| `ffh_region_lru` | before, evicted, after, pinned, stale_entities | 淘汰錯格／slot 殘影 |
| `ffh_projection` | state_units, grid_markers, actors, discoveries | derived view 重複／過期 |
| `ffh_layer_chain` | L0 unit, L1 op/squads, L2 token, outcome, final | 直跳、錯 unit、二次結算 |
| `ffh_savepoint` | layer, parent, token, hash, live_enemies | 中途讀檔失憶 |

輸出必 ASCII、單行、穩定 key=value；FAIL 退出前仍要印出實際值。

## 3. Gate 對照

| Gate | 自動驗收 | 失敗時 |
|---|---|---|
| **G0 state** | 實際 save→離開→load；sentinel 與 world AI 相同 | 不做任何新內容 |
| **G1 importer** | fixture golden + 正式重跑 diff=0 | 不擴地圖／城市 |
| **G2 slot pool** | A/B 保存、淘汰、slot reuse、save/load | 回到 instance 設計，不做 generator |
| **G3 deterministic** | 同 key layout/spawn hash；全域 RNG 對照不變 | 改 local PRNG／blueprint，不用 `rng.seed` |
| **G4 layer chain** | 勝／退／重送 outcome／四處 savepoint | 不量產軍團／地城 |
| **G5 scale** | pool 滿載 save 大小與載入時間在預算內 | 降 cap／縮 map／減 persistent entity |
| **G6 human** | 使用者回報尺度、可讀性、節奏 | 只改呈現／節奏，不否定自動正確性 |

## 4. 存檔測試不是 table 測試

M0 必補一條真正的 restart harness；只 `table.clone()`、只看 `game.party.ffh` 當下存在、
或只跑 `verify` 都不算。最少流程：

1. probe 寫入 sentinel（AC、unit position、L1 pin、L2 token）。
2. 呼叫正式 save，退回主選單／終止引擎。
3. 用同 scratch home 載入該角色，不可重新 autobirth。
4. `ffh_state`／`ffh_savepoint` 比對全部 sentinel。

若現有 `playtest.sh start` 會清 scratch，就先給工具加 `resume --home/state`，或做專用
headless fixture；不要把人工 UI 操作寫成唯一測法。

## 5. 地圖與連通

每張 L1/L2 生成後自動檢查：

- up/return 存在且在 bounds；每個必要出口由 A* 可達。
- site/unit 格不會被 region action 當純地形。
- actor 不蓋入口；NPC 都有 `name`。
- `objects.lua` 有合法 object list，除非該 template 明確 `no_loot=true`。
- 同 slot 重用後，舊 actor、物件、`level.data` token 全為 0／nil。

## 6. 效能／容量預算

M5.2 實測而非先猜正式 cap；記錄：

| 狀態 | 指標 |
|---|---|
| 空池 | save bytes、載入秒數 |
| L1=12/L2=48 | 同上、zone 切換秒數 |
| L1=24/L2=96 | 同上、peak memory（能取到才記） |
| 淘汰 20 次 | save 是否持續無界增長、slot stale count |

開發預算：相對空池 save 增量 ≤100 MiB、單次 zone 切換 ≤10 秒；超過即觸發 G5，
不是把預算悄悄改大。正式門檻由使用者實機後定。

## 7. 使用者驗收

沿用 `wf/WAIT_USER.md` 現有 FFH 項，不重複新增：大地圖比例、地形轉譯、入口／圖標可讀性、
L1 尺度、proxy sprite、三層節奏。AI 可提供 shot 與 probe，但不自行判斷畫面、手感、平衡。
