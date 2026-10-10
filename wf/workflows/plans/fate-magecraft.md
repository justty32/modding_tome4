# 實作計畫：型月式組成魔術（tome-magecraft 垂直切片）

← [plans](README.md)｜對應 [fate-magecraft spec](../specs/fate-magecraft-design.md)｜2026-08-11

```text
Done when: v0.1–v0.3 的檔案、資料契約、任務順序、引擎證據 gate、selfcheck、probe 與
           headless 驗收都精確到可逐項實作；vendor 缺失與必須由使用者判斷的手感不被冒充完成。
```

## 0. 本輪範圍

先做一條能回答核心問題的垂直切片：

```mermaid
flowchart LR
    A[揭露先天回路] --> B[取得 Od]
    B --> C[刻印一個組成式術式]
    C --> D[從泛用槽施放]
    D --> E[二/三節倒數]
    E --> F{移動或受擊?}
    F -->|是| G[中斷且不退 Od]
    F -->|否| H[發動並累積 heat/control]
```

包含 v0.1–v0.3；不含城市、迷宮、從者、正式開通任務、令咒內容與美術。後者只有在
組成式術式與多回合節奏成立後才值得做。

## 1. 固定資料契約

actor 的可存檔資料只有純值，不保存函式、talent 定義或 entity：

```lua
actor.magecraft = {
  schema = 1,
  opened = true,
  circuits = { quantity = 30, quality = 3 }, -- 先天，揭露後永不成長
  affinity = "fire",                         -- 先天，v0.4 才套完整效果
  origin = nil,                               -- v0.4 才啟用
  control = 0,                                -- 後天熟練
  heat = 0,
  sigils = {
    [1] = { element="fire", system="interference", verses=1 },
  },
}
```

- Od 本身使用引擎 resource 欄位，不重複塞進 `magecraft`。
- 所有讀取先走 `state.ensure(actor)`，負責預設值、schema migration、移除不存在的配方 id。
- 回路數與品質只揭露一次；`control` 才是使用成長值，避免違反取材設定。
- `formula.lua` 只吃 `profile + recipe + context` 純資料，禁止讀 `game` 或 actor。

## 2. 預定檔案

```text
self_mods/tome-magecraft/
  init.lua
  hooks/load.lua
  data/resources.lua
  data/timed_effects.lua
  data/lib/schema.lua
  data/lib/state.lua
  data/lib/formula.lua
  data/lib/caster.lua
  data/talents/magecraft.lua
  overload/mod/dialogs/MagecraftCircuitDialog.lua
  overload/mod/dialogs/MagecraftSigilDialog.lua
tools/probes/magecraft.lua
tools/probes/magecraft_cast.lua
```

若引擎原始碼證明需要攔截移動／受擊，再新增最小的
`superload/mod/class/Actor.lua`；在 §3 Task 7 前不先建空 superload。

## 3. Bite-sized tasks

### Task 1 — 補齊引擎證據

1. vendor 到齊後先執行 spec §11 對應 gate，不用等七項全部完成。
2. 結論寫回 `docs/knowledge/`，每條附實際 `vendor/...:line`。
3. 若證據推翻設計，先改 spec／本計畫，再寫 addon。

驗證：v0.1 前至少完成 `defineResource`；v0.2 前完成 hotkey；v0.3 前完成倒數、move/hit、
自傷三項。世界座標與 `max_od` 暫不需要。

### Task 2 — addon 骨架與載入順序

1. 建 `init.lua`：`for_module="tome"`、`version={1,7,6}`、`addon_version={0,1,0}`、
   `data/hooks/overload=true`。
2. `ToME:load` 順序固定為 resource → timed effects → talents → lib 初始化。
3. 加 `[MAGECRAFT] selfcheck ...` 與最後的 `[MAGECRAFT] hook complete`。

驗證：`tools/lint.sh tome-magecraft`；`tools/verify.sh tome-magecraft` 必須看見所有 selfcheck OK、
無 `Lua Error`。

### Task 3 — state 與 Od（v0.1）

1. `schema.lua` 定義合法元素、系統、節數、schema 版本；不得依賴引擎。
2. `state.ensure/open/reveal/refill` 是唯一狀態入口，重複呼叫必須冪等。
3. 註冊 Od resource 與隱藏 pool talent；`open` 同時學 pool talent並把 Od 補滿。
4. 回路 roll 接受注入 RNG，headless 測試使用固定 seed；一般遊戲才用引擎 RNG。
5. 回路面板只讀 state，顯示 quantity／quality／control／Od／heat。

驗證：probe 連續 `open` 兩次值不變；Od 存取器不是 0；存檔→讀檔後回路與 Od 一致；舊／空
state 經 `ensure` 能升成 schema 1。

### Task 4 — 純函數術式求值（v0.2）

`formula.evaluate(profile, recipe, context)` 固定回傳：

```lua
{
  valid=true, name="単節・火・干渉", od_cost=18, cast_turns=1,
  range=6, radius=0, power=42, damage_type="FIRE", heat=1,
  effect={kind="bolt", rider="burn"}, warnings={},
}
```

另提供 `valid`、`why_invalid`、`describe`、`diff`。第一批只開 3 属性 × 3 系統 × 単節；
至少六個有效 recipe 的 `effect.kind/rider/targeting` 真正不同。禁止「只換傷害色」湊滿矩陣。

驗證：selfcheck 用固定 profile 驗 exact values、無效組合原因、單調性（節數增加時成本／威力不下降）、
輸入 table 不被修改。純函數測試通過後才接 UI。

### Task 5 — 刻印盤與八個泛用槽（v0.2）

1. 靜態註冊 8 個槽位天賦，行為只讀 `actor.magecraft.sigils[i]`。
2. 尚未刻印的槽不可施放；已刻印槽的 `info` 顯示動態名稱與 exact formula 結果。
3. 刻印盤左欄選槽、右欄逐步選属性／系統／節數；確認前只算假想狀態，不改 actor。
4. UI 確認時才經 `state.setSigil` 寫入；取消必須零副作用。

驗證：probe 刻印／覆寫／取消；8 槽資料存檔往返；開、關 dialog 不吃回合；hotkey 名稱的已知限制
依 §11-3 實證記錄。

### Task 6 — 単節施放（v0.2）

1. `caster.begin(actor, slot)` 重新求值、檢查目標與 Od，成功後一次扣款。
2. `caster.resolve` 依 `effect.kind` 分派，不在 talent action 複製公式。
3. 単節只吃正常一回合，不建立倒數 effect；失敗／取消 targeting 不扣 Od。
4. 成功後增加 heat 與 control，control 有遞減上限，不改回路 quality。

驗證：headless 對固定 dummy 施放至少 bolt、ward、reinforcement；逐項斷言 Od、傷害／effect、heat、
control 與回合消耗。

### Task 7 — 二／三節倒數與中斷（v0.3）

1. formula 的 `verses_to_turns={1,2,3}` 是可替換資料表，不硬編在 caster。
2. 多節開始時扣 Od、保存**純資料** pending cast（slot、recipe snapshot、target 座標、剩餘回合）。
3. 每回合倒數；讀檔後能繼續。發動時重新驗證地圖與目標，無效則安全失敗。
4. 受擊／移動中斷，不退 Od；中斷只清本次 pending，不破壞刻印配方。
5. 同一 actor 同時只能有一個 pending cast。

驗證：正常完成、受擊中斷、移動中斷、詠唱中存讀檔、目標死亡／換圖、重複開始六條 probe；
每條印 before/after 純文字斷言。

### Task 8 — 過熱（v0.3）

1. 成功施術才累積 `verses^2`；一般回合衰減 1，休息清零。
2. 閾值由 quality 修正；中熱加詠唱，重熱加耗魔並造成回路灼傷。
3. 自傷路徑依 spec §11-6 的引擎證據選，避免誤觸施術中斷或反傷遞迴。

驗證：連放至三區間，斷言 cast_turns／od_cost／HP；等待衰減；休息清零；沒有遞迴 Lua Error。

### Task 9 — v0.3 生死關

自動化完成後執行：

```bash
tools/lint.sh tome-magecraft
tools/verify.sh tome-magecraft
tools/playtest.sh start tome-magecraft --cheat --birth default
tools/playtest.sh probe magecraft
tools/playtest.sh probe magecraft_cast
```

AI 只讀 probe 與 log，不讀 screenshot。使用者之後在可玩的環境親自判斷：

- 站 2–3 回合是否有策略感，還是只剩挫折；
- 受擊不退 Od 是否太殘酷；
- 3–5 發耗盡一池是否太短；
- 刻印盤是否比選固定天賦更有「自己組術式」的感覺。

若多回合不好玩，只替換 `verses_to_turns` 為 `{1,1,1}`，保留成本、威力、heat 與全部配方資料；
重跑 lint + verify + playtest，再決定 v0.4 之後是否繼續。

## 4. 驗收證據矩陣

| 主張 | 足夠證據 | 不足證據 |
|---|---|---|
| addon 能載入 | verify 的 hook complete、selfcheck 全 OK、0 Lua Error | lint |
| 狀態可存讀 | 同一角色 save/load 前後 probe exact values | `state.ensure` 單元測試 |
| 組成式不是固定技能清單 | UI 可重刻 + 同槽施放不同 effect 的 probe | 有 8 個靜態槽天賦 |
| 詠唱會正確完成／中斷 | 六條 Task 7 場景 probe | timed effect 能註冊 |
| 系統好玩 | 使用者實機回報 | verify、probe、截圖 |

## 5. 2026-10-10 接續實作

本機 Manjaro 已具 vendor、LuaJIT、遊戲與 Xvfb；上次 Windows 的環境阻塞已解除。
`501e7e5` 已提交初稿，本輪接續修正並補驗收，實際狀態見
[SESSION-LOG](../../SESSION-LOG.md)，玩法與測試入口見
[addon README](../../../self_mods/tome-magecraft/README.md)。

相較初始任務清單的明確實作選擇：

- 先註冊 pool talent 再 resource，library 在載入 data 前可用。
- 採隱藏 pool 的 `callbackOnActBase`＋純值 pending，狀態效果負責顯示與驅散中止；
  是基礎回合延遲，不封鎖原版其他技能。每次詠唱最多三回合。
- 有效矩陣七組×三節；火／投影與地／投影未有獨立效果，先禁止。
- 三欄獨立組合，確認才寫入；不是列出 27 個預製選項。
- 開發期新角色與 Escape 選單可開通，正式區域門檻仍留到 v0.5。
- 自動化用固定測試 actor／記憶體關卡、真正 Player 休息與 entity ZIP 存讀；
  不以附近剛好有沒有敵人作為驗收條件。完整遊戲重啟不是 entity ZIP 測試的主張。
