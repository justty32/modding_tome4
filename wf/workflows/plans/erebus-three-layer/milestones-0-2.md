# M0–M2：存檔、L0 與 L1

← [計畫入口](README.md)｜測試矩陣見 [verification](verification.md)

每個 task 都先 `lint`；要宣稱可動必須再 `verify`。同一期全部 probe 綠才進下一期。

## M0 — 讓 prototype 的狀態可信

### M0.1 固定 baseline 與身分

- 保留 `tome-fall-from-heaven`／`fall-from-heaven`，不建立第二個 addon。
- 把現有 FFH 模組補進 `wf/workflows/common/code-map/ADDONS.md`。
- 記錄現有 6 支 FFH probe 的 baseline；不得拿 2026-08-08 舊輸出冒充新結果。

驗收：`lint`、`verify`、`ffh_ai`、`ffh_ai_map`、三支 skirmish probe 都有本次輸出。

### M0.2 修 canonical state 與 migration ★

新增 `data/ffh/state.lua`；修改：

- `world-ai.lua`：所有 API 收／取 `game.party.ffh.world_ai`。
- `hooks/load.lua`：載入 state facade，selfcheck schema/migration API。
- `superload/mod/class/Player.lua`：只經 facade ensure；進 L0 必重投影。
- `worldmap-{projection,actors}.lua`、`skirmish.lua`、現有 probes：不再直接建 `game.ffh_ai`。

載入舊 prototype save 時，若只有 `game.ffh_ai`，搬入 schema v1；完成後重建相容 alias。
migration 必冪等，未知較新 schema 要 fail closed，不可靜默重置世界。

驗收：新檔、模擬舊檔、同檔第二次 migration 三例；實際 save→離開→load 後
`civ_turn`、unit id/位置、log 與 AC sentinel 完全相同。

### M0.3 封住現有重複遭遇污染

目前 `skirmish` 是固定 `persistent="zone"` level 1；下一場可能拿到上場屍體與 resolved flag。
在 M3 instance pool 前先採安全過渡：每次進場強制建立乾淨 level，且 context 落到
`level.data` 後清全域 pending；resolve token 要冪等。新增「連打兩場」probe。

驗收：兩場 unit id 不同、第二場仍有 4 個活敵、第一場 outcome 不會移除第二支 unit。

## M1 — L0 可重生、可路由、可相信

### M1.1 把一次性 import 變成可重跑工具 ★

新增：

- `tools/import-ffh-world.sh`：參數、來源檢查、輸出編排。
- `tools/lua/import_ffh_wbsave.lua`：WBSave parser／terrain mapping／site extraction。
- `tools/fixtures/ffh/minimal.CivBeyondSwordWBSave`：合成小 fixture，不放 FFH 原文。

正式來源只放 `vendor/ffh/`（唯讀、ignored）或由 `FFH_SOURCE_DIR` 指定；生成並比對
`worldmap.lua`、`black-tower-sites.lua` 與 source checksum manifest。不得再依賴 `/tmp/...`。

驗收：fixture golden test；正式檔重跑 diff 為零；84×52、9 城、1 起點的計數不變。

### M1.2 每個 L0 site 都帶身分

新增 `data/ffh/site-router.lua`；`FFH_CITY`／`FFH_START` 的 `change_level_check` 依 L0 座標
解析 site id，呼叫統一 transition API並 return true 擋掉預設共用 level 1。
先把 9 城＋營地分配固定 site slot；不存在座標要顯式拒絕並印 `[FFH.ROUTE] FAIL`。

驗收：probe 逐一走 10 個座標，回報 10 個不同 id/正確 owner，往返仍落回原 L0 座標。

### M1.3 L0 projection 與 director 是 derived view

- `worldmap-projection.lua` 同時投影 unit 與 discovery；每次進 L0 先清舊 overlay／actor再重建。
- `world-rules.lua` 不得跨海／穿不可走地；移動只吃 importer 產生的 passability facts。
- production/capture 保持資料表規則，不新增玩家建城、外交或科技 UI。

驗收：重建兩次 actor/marker 數不增加；save/load 後 marker 與 canonical units 一致；
至少一條跨海捷徑被拒絕，一條陸路能到目標。

## M2 — L1 instance engine 與內容

### M2.1 先做兩格 slot spike ★

新增 `data/ffh/instances.lua` 與最小 `data/zones/region/`；固定 `max_level=2`、
`persistent="zone"`、`save_per_level=false`。用正常 `changeLevel(slot, Zone object)`，不使用
temporary shift。先只做 A/B 兩張可辨識地圖。

驗收：A 改動後去 B 再回 A仍在；save/load 仍在；淘汰 A、重用 slot 後沒有 A 的 actor／物件。
任一項失敗就停，不寫 region generator。

### M2.2 deterministic region generator

新增 `local-rng.lua`、`region-context.lua`、`region-layout.lua`。輸入固定為
`terrain + civ influence + city influence + AC band + seed`；輸出 inline ASCII map、入口、
spots 與 spawn plan。第一版只支援 forest／plain／hell 三地形與 owner／none 兩類。

驗收：同 key hash 相同；不同 terrain/owner/AC 至少各改變一個可觀察欄；生成不得改變
全域 RNG 的對照序列；入口到每個出口 A* 可達。

### M2.3 「進入區域」與 L1 生命周期

- 新增全職業 world action/talent，只在 FFH L0 純地形格可用；site/unit 格拒絕。
- L1 registry 正式設 24 slots；每次進入更新 `last_visit`。
- LRU 排除 current、`pinned`、active quest；清除後保留 `seed/cleared/discovery` 小資料。
- authored `site` zone 與 generated `region` zone 分開；site 不佔 LRU。

驗收：荒野可進／回、site 格不能鑽；第 25 格只淘汰正確 LRU；pinned 不動；重生成
layout hash 相同且 unique reward 不重生；save roundtrip 全部成立。
