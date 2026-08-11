# 三層責任與資料流

← [計畫入口](README.md)

## 1. 層級契約

| 層 | 一格／一個 instance 代表 | 可存在的實體 | 負責 | 不負責 |
|---|---|---|---|---|
| **L0 world** | 一片地方／城市／軍團位置 | 軍團、商隊、永久地標 | 長距離旅行、world director、入口投影 | 個人戰鬥、任務房間 |
| **L1 region/operation** | 城市周邊、荒野區域、軍團戰場 | 團隊、村落、營地、遺跡、個人 | 探索路線、團隊選擇、通往 L2 | 完整單場戰鬥的結果細節 |
| **L2 encounter/activity** | 一場戰鬥、地城層、城市區塊 | 個人 actor／物件／陷阱 | ToME 尺度戰鬥、任務互動、掉落 | 再開第四層 |

城市／營地的現有 34×20 地圖先視為 **authored L1 hub**；日後市集、神殿、地城等
具體區塊才是 L2。軍事鏈固定為 L0 軍團 → L1 戰場 → L2 小隊遭遇；現有
L0 → `skirmish` 直跳只保留到 M3 取代為止。

```mermaid
flowchart LR
  L0[L0 world] -->|site / enter region / army| L1[L1 region or operation]
  L1 -->|squad / delve / district| L2[L2 encounter or activity]
  L2 -->|outcome + parent token| L1
  L1 -->|operation summary| L0
```

## 2. Canonical state 只有一份

目標 root：

```lua
game.party.ffh = {
  schema_version = 1,
  ac = { value = 0, triggered = {} },
  world_ai = { cities = {}, units = {}, civ_turn = 0, log = {} },
  instances = { L1 = {...}, L2 = {...} },
  discoveries = {},
  transition = nil,
}
```

理由：ToME `Game:save()` 是 allowlist，保存 `party` 卻不保存任意 `game.*` 欄位；
現有 `game.ffh_ai` 因而不能當真相。M0 要由 facade 把舊 table 搬進 `game.party.ffh.world_ai`，
`game.ffh_ai` 只可在載入後重建成相容 alias，不能再被任何新碼直接建立。

Ownership：

- `state.lua`：schema、migration、`ensure()`、slot/discovery 的唯一寫入口。
- `world-ai.lua`：只讀寫 `state.world_ai`，不擁有存檔根。
- zone／level：保存地圖與現場 actor；`level.data.ffh_instance_key` 只指回 registry。
- projection：完全是 derived view；進 L0 時由 state 重建，不進 canonical state。
- pending encounter／return context：進 L2 前寫 `state.transition`，落到 `level.data` 後清掉。

## 3. Instance 不用無限動態 zone

目標固定三組 zone：

| zone | levels | 保存策略 |
|---|---:|---|
| `fall-from-heaven+site` | 劇本具名 site 固定 slot | 永久，不進 LRU |
| `fall-from-heaven+region` | L1 slots 1–24 | `persistent="zone"`、`save_per_level=false`、LRU |
| `fall-from-heaven+encounter` | L2 slots 1–96 | 同上，獨立 LRU |

引擎會把同 zone 的 level 放在 `zone.memory_levels[lev]`，離開 zone 時整包寫回 `.teaz`。
分配新 instance 時先 `Zone.new(fixed_name)` 載入池，清掉被淘汰 slot 的 level
（不得淘汰 current／pinned／有 active quest 的），再把 Zone object 傳給 `game:changeLevel(slot, zone)`。
slot 重用前必須 `level:removed()`、關 map、清 `memory_levels[slot]`，並由 probe 證明無舊 actor。

不用每格一個 persistent dynamic zone，因為引擎沒有安全的 per-zone delete API；也不用
temporary shift，因為它不能做 L0→L1→L2 巢狀返回。正常換 zone 加自己的 parent token
比較可測、可存、可遷移。

## 4. Key、slot 與返回

- L1 key：`world:<x>,<y>`；軍團戰場：`army:<unit_id>:<operation_seq>`。
- L2 key：`<L1-key>/enc:<local_id>:<generation>`。
- registry entry：`slot, seed, kind, parent, last_visit, pinned, cleared, version`。
- `parent` 永遠存 `{zone, slot, x, y, token}`，不靠全域「上一張圖」猜。
- 每個 outcome 帶唯一 token；`resolved[token]=true` 後再送一次必須 no-op。

L2 勝負先回寫 L1 squad／地點；L1 結束才彙總到 L0 unit／discovery。撤退也走同一條資料流，
只換 outcome，不另寫捷徑。

## 5. 生成資料流

```mermaid
flowchart TD
  WB[FFH WBSave / XML] --> IMP[可重跑 importer]
  IMP --> MAP[L0 map + sites + terrain facts]
  MAP --> CTX[terrain + civ + city influence]
  ST[party state: AC + discoveries] --> CTX
  CTX --> REG[instance registry]
  REG --> GEN[local PRNG + inline Static map]
  GEN --> LEV[L1/L2 level]
  LEV --> OUT[outcome token]
  OUT --> ST
  ST --> PROJ[L0 derived projection]
```

同 key 的 seed 只由 stable world seed + key 算；不要呼叫全域 `rng.seed()`，因為 C API 只會
重設全域 stream，沒有保存／還原 RNG state（`src/core_lua.c:3717-3725,3901-3913`）。
使用 addon-local PRNG 先產 ASCII layout／spawn plan，再交 Static 的 `inline_map` 載入。

初次建立時凍結 layout 與具名獎勵；AC 改變只更新 ambient spawn／對白／腐化 overlay，
不把玩家熟悉的地形整張洗掉。被 LRU 淘汰後同 seed 還原 layout，`cleared` 阻止獨特獎勵重生。

## 6. 目標檔案責任

| 檔案 | 職責 |
|---|---|
| `data/ffh/state.lua` | schema、migration、canonical access |
| `data/ffh/instances.lua` | key/slot、LRU、pin、parent、outcome token |
| `data/ffh/region-context.lua` | terrain／勢力／AC 純函式 |
| `data/ffh/local-rng.lua` | 不碰全域 RNG 的 deterministic PRNG |
| `data/ffh/region-layout.lua` | inline ASCII map 與 spawn plan |
| `data/ffh/transitions.lua` | L0↔L1↔L2 唯一轉場 API |
| `data/zones/{site,region,encounter}/` | zone 定義、grid/list；不持有世界規則 |
| `worldmap-projection.lua` | 將 units/discoveries 投影到 L0，進場可重建 |
