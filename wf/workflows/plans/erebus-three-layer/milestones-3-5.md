# M3–M5：L2、跨層整合與出貨

← [計畫入口](README.md)｜前置 [M0–M2](milestones-0-2.md)

## M3 — 真正的 L2 與軍團鏈

### M3.1 L2 slot pool ★

新增 `data/zones/encounter/`，以 `instances.lua` 的獨立 L2 pool 管 96 slots；
`persistent="zone"`、`save_per_level=false`。把現有 `skirmish` map/NPC/controller 搬成
第一種 encounter template，舊 short name 留 migration／拒絕提示後移除引用。

每個 L2 entry 必帶 `parent`、`outcome_token`、`unit_id/squad_id`；L2 exit 只呼叫
`transitions.resolveAndReturn()`，不能自己直改 world unit。

驗收：兩個 encounter 並存不串資料；L2 save/load 後 parent/token/活敵一致；L2 LRU 不會
淘汰目前戰鬥或未完成任務。

### M3.2 補上 L1 battlefield

world unit 碰撞改為：

1. 建／重開 `army:<unit_id>:<seq>` L1 operation，pin 到結束。
2. 依 strength 產生 squad spots、command spot、撤退邊界。
3. 接觸 squad 才開 L2；勝利回 L1 移除 squad，撤退保留。
4. squad 比例／command 結果達門檻後，才彙總到 L0 unit。

先只做 `warband` 一種、2 squads、全殲／撤退兩結果。不得同時擴兵種內容。

驗收：L0→L1→L2→L1→L0 全鏈；勝利移除正確 unit，L2 撤退只保留 squad，L1 撤退保留
world unit；同一 outcome token 重送不二次結算。

### M3.3 返回與故障恢復

`transitions.lua` 是唯一轉場入口；每次先寫 party state transaction，再 change level，進場成功
才 commit。載入時若發現 pending transaction：能由 `level.data` 對上就完成，否則回安全 parent
並印可判讀 error，不可把玩家留在 nil zone。

驗收：在 L1、L2、結算前後四個點各做 save/load；強制重跑 resolve；玩家座標與狀態都正確。

## M4 — AC、探索固化與可玩的世界變化

### M4.1 AC 核心

在 `state.ac` 實作 clamp、data-driven source、一次性 threshold；先只做 0、30 兩檔。
所有改動走 `ac.lua:add(source_id)`，禁止 quest/talent 直接加數字。

驗收：跨 30 只觸發一次；降回再升不重播；save/load 保留 value/triggered；新 L1 region 的
ambient/spawn plan 可觀察地不同。

### M4.2 discovery 回投 L0

L1 找到具名地點時寫 `state.discoveries`、pin 對應 entry；L0 projection 用 overlay 顯示入口。
canonical worldmap terrain 不永久改寫。重複發現同 id 必冪等；任務取消要正確解除 pin。

驗收：發現→回 L0 有 marker→直接進 site/L2；清 projection 再建仍在；舊存檔無 marker 時可重建。

### M4.3 world director 接上結果

L1 operation outcome 才能改 `world_ai.units/cities`；projection 只讀。AI movement 加地形成本、
佔位與 deterministic tie-break。capture 若保留，只改 owner 與生成 context，不開 4X UI。

驗收：probe step 的 unit 數、座標、owner 與地圖 actor一一對上；20 turns 不跨不可走格、
不出界、不產生重複 id。

## M5 — Black Tower 垂直切片與量產 gate

### M5.1 authored slice

只完成三個內容單元：Lanun 登陸營地、一座 Sheaim 城、一個周邊 delve；每個有可到達 NPC、
一個手寫任務、低／中／高 AC 開場白。城市共用 prototype 必在此拆成 site context，
不要求先做 9 份美術。

驗收：逐格走到 NPC／出口；任務從 grant 到 done；至少一個選擇改 AC；中文與英文 locale 都載入。

### M5.2 整合 gate

全新 scratch 跑完整鏈兩次（一次勝、一次退），再跑 mid-L2 save/load；記錄 save 大小、
L1/L2 各 0/半滿/滿池的載入時間。任何 cross-layer FAIL 都先修，不平行量產城市。

驗收命令與輸出格式見 [verification](verification.md)。整合後才明確跑一次
`tools/deploy.sh tome-fall-from-heaven` 交使用者；verify/playtest scratch 不算交付。

### M5.3 使用者 gate 與下一張地圖決策

使用者只判斷：大地圖比例／圖標、L1 尺度、L0→L1→L2 節奏、proxy sprite、數值手感。
AI 不讀截圖判畫面。通過後才選：

- A（建議）：先補齊 Black Tower 9 城，作完整 scenario campaign。
- B：改做多 scenario 選單。
- C：移植 `PrivateMaps/Erebus.py`，追求全文明程序世界。

這題不阻擋 M0–M5.2，但阻擋「全部文明」量產。結果同步回 Erebus spec 與 roadmap。

## M6+ — 長期內容線（不在本 plan Done 內）

- 法球／宗教／AC 80–100／四騎士／三結局。
- 一城一契約平行量產；共用 schema、hooks、state 只由整合者改。
- 每城仍須 lint、verify、逐格連通、任務與 AC probe；最後由整合者跑合併版。
