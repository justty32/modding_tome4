# 組成魔術：施術、成長與召喚的引擎接縫

本頁記錄 `tome-magecraft` 完整機制開發所採用的 ToME 1.7.6 引擎接縫，
涵蓋正式開通、研究、施術、固定結界、從者與功能區域；不以原型出生自動開通為入口。
2026-10-10 以本機解壓的 `vendor/t-engine4/` Lua 原始碼複驗；以下路徑可直接定位，
不再引用 Windows 工作區的封裝檔路徑。

## Od 資源

- `defineResource` 會為每個資源產生 getter／increment／min／max 存取器；同 short name
  直接 assert，且 actor 建立時才依定義初始化資源欄位：
  `vendor/t-engine4/engines/te4-1.7.6/engine/interface/ActorResource.lua:45-73,127-135`。
- 有 pool talent 的資源，getter 只有在 actor 已學該 talent 時才回實值，否則回 0：
  `vendor/t-engine4/engines/te4-1.7.6/engine/interface/ActorResource.lua:87-107`。所以「開通回路」必須同時學
  `T_MAGECRAFT_OD_POOL`。
- 資源自然回復由 `regen_prop` 每回合加值：
  `vendor/t-engine4/engines/te4-1.7.6/engine/interface/ActorResource.lua:185-195,202-210`。Od 要做到戰鬥中不自然回復，
  只需把 `od_regen` 留在 0；不必攔截戰鬥狀態。

## 不需 superload 的詠唱狀態機

開通回路時學會隱藏 passive pool talent；非 sustained 天賦首次學會即註冊回呼
（`vendor/t-engine4/modules/tome/mod/class/Actor.lua:5116-5127`），
`fireTalentCheck` 透過 `callTalent(tid, event, ...)` 呼叫它
（`vendor/t-engine4/modules/tome/mod/class/Actor.lua:6201-6226`）。可用事件與限制如下：

| 事件 | 可用掛點 | 原始碼證據 |
|---|---|---|
| 非世界地圖、未死亡 actor 的基礎回合（timed effects 之後） | `callbackOnActBase` | `vendor/t-engine4/modules/tome/mod/class/Actor.lua:641-647` |
| 移動完成 | `callbackOnMove(moved, force, ox, oy, x, y)` | `vendor/t-engine4/modules/tome/mod/class/Actor.lua:1388-1391,1519-1523` |
| 扣生命前的傷害處理尾段 | 受擊者的 `callbackOnHit(cb, src, death_note)`，傷害在 `cb.value` | `vendor/t-engine4/modules/tome/mod/class/Actor.lua:2999-3021` |
| 傳送 | `callbackOnTeleport` | `vendor/t-engine4/modules/tome/mod/class/Actor.lua:1693-1701` |
| 休息開始／停止／是否繼續 | `callbackOnRest("start"/"stop"/"check")` | `vendor/t-engine4/modules/tome/mod/class/Player.lua:1018,1031,1036-1037,1107` |

`callbackOnMove` 的 `x, y` 是請求座標；`moved` 也可能因原地攻擊冰封而為 true。
判定真正位移應比較 `ox, oy` 與回呼當下的 `self.x, self.y`，不是單看 `moved`：
`vendor/t-engine4/modules/tome/mod/class/Actor.lua:1388-1407,1519-1525`。

`callbackOnHit` 在**受擊者**的 `onTakeHit` 尾段觸發，不是攻擊者命中回呼。
`cb.value > 0` 表示此階段尚有傷害；後續 hook 與 unstoppable 仍可改變數值，
故不能稱為「實際扣除生命大於零」：
`vendor/t-engine4/modules/tome/mod/class/Actor.lua:3013-3021,3042-3052`。
真正扣生命在 `vendor/t-engine4/modules/tome/mod/class/interface/ActorLife.lua:41-49`；
`Actor:takeHit` 經此介面處理後才發攻擊者的 `callbackOnDealDamage`：
`vendor/t-engine4/modules/tome/mod/class/Actor.lua:3055-3078`。
自傷若不應中斷詠唱，要在呼叫 `takeHit` 前後設短暫 guard。

休息的 `start` **不代表已通過安全檢查**：`restInit` 先 `onRestStart()`，再 `restCheck()`；
因此在 `start` 無條件補滿 Od／清熱會讓敵人在場的失敗休息也回復：
`vendor/t-engine4/engines/te4-1.7.6/engine/interface/PlayerRest.lua:28-55`。
玩家的 `restCheck` 先檢查對話框與可見敵人，之後才檢查資源與 `callbackOnRest("check")`；
後者回 true 可要求繼續休息，並非每個休息步都必定執行到：
`vendor/t-engine4/modules/tome/mod/class/Player.lua:1037-1045,1085-1107`。

多回合 pending cast 只保存 slot、recipe snapshot、目標座標與剩餘回合等純值；
`callbackOnActBase` 倒數，移動／傳送／受擊回呼清除 pending。actor 的一般欄位交給既有存檔路徑，
不用把函式或 talent 定義塞進存檔：`Savefile:saveObject` 呼叫物件的 `save()`，
`class:save` 將物件與排除欄位交給 `core.serial`：
`vendor/t-engine4/engines/te4-1.7.6/engine/Savefile.lua:142-151`、
`vendor/t-engine4/engines/te4-1.7.6/engine/class.lua:443-476`。
這是 Lua 層可證明的序列化入口，不等於已證明實際存讀檔往返；C serializer 不在本地。
另 actor 明確排除 `resting`，休息狀態本身不應當作可持久化進度：
`vendor/t-engine4/modules/tome/mod/class/Actor.lua:75-76`。

## 投射、實際命中與自傷

- `Target:getType` 的預設是 `selffire = true`、`friendlyfire = true`、`actorblock = true`；
  `ball` 不會自動排除施法者，`bolt` 則設 `stop_block = true`：
  `vendor/t-engine4/engines/te4-1.7.6/engine/Target.lua:614-629,679-696`。
- 射程、地形與途中 actor 可改變落點，選取座標不等於實際命中座標：
  `vendor/t-engine4/engines/te4-1.7.6/engine/Target.lua:487-538`、
  `vendor/t-engine4/engines/te4-1.7.6/engine/interface/ActorProject.lua:91-124,220-221`。
- `project` 先收集作用格，再逐格檢查 `projected`、排除 actor、自傷／友傷規則；
  通過後才呼叫 damage projector 或函式型 `damtype(px, py, t, self)`：
  `vendor/t-engine4/engines/te4-1.7.6/engine/interface/ActorProject.lua:242-269`。
  附加效果應在此函式內讀取實際格子的 actor，不能投射後只對最初選取的 actor 加效果，
  否則會漏掉範圍命中、對牆後目標加效果，或漏掉攔截 bolt 的 actor。
  這裡的「命中」指通過投射格過濾，不保證抗性／護盾後有正的生命損失。

## 目前 addon 採用的施術行為

- `caster.lua:validateTarget` 在扣 Od 前檢查座標、射程及 `canProject`；bolt 允許途中敵人攔截。
  詠唱完成重新檢查固定格子，不追蹤 actor 身分。`resolve` 的實際投射 callback 同時做元素傷害
  與 `resolver.lua:rider`；使用已命中 actor 集合，避免擊退後重複傷害。
  路徑：`self_mods/tome-magecraft/data/lib/caster.lua:33`（`validateTarget`）、
  `self_mods/tome-magecraft/data/lib/resolver.lua:28`（`rider`）。
- `caster.begin` 拒絕荒野施術、未研究配方及不合法支援目標。計算為一回合的術式與令咒即發直接解析；
  即發解析失敗退 Od，令咒強化旗標還原。多回合 pending 被中斷則不退 Od。
  `remaining = cast_turns` 由基礎回合減 1；換區域由 `Game:changeLevel` hook 立即清理，tick 亦有守衛。
  來源：`self_mods/tome-magecraft/data/lib/caster.lua` 的 `begin`、`interrupt`、`tick`；
  `self_mods/tome-magecraft/hooks/load.lua` 的 `Game:changeLevel` hook。
- 詠唱是**基礎回合延遲**，期間移動、傳送、受傷、休息或詠唱效果移除會中斷；
  不封鎖其他原版技能。判斷見 `self_mods/tome-magecraft/data/talents/pool.lua:15-40`、
  `self_mods/tome-magecraft/data/timed_effects.lua` 的 `MAGECRAFT_CHANTING.deactivate`。
  不同速度不保證經過相同玩家行動數；引擎基礎回呼限制見上表。
- 過熱 `tick` 的 `takeHit(ceil(max_life * 0.01))` 最少 1 點，之後散熱 1。
  `__magecraft_backlash` 只略過 addon 受傷中斷，沒有跳過引擎傷害處理，最終失血未必等於傳入值。
  一般區域休息在 `resting.cnt > 0` 的 tick 清熱並回復 `ceil(max_od / 10)`；
  荒野改在 `callbackOnRest("check")` 按 cnt 增量回復，重複 check 不重複補。
  來源：`self_mods/tome-magecraft/data/lib/caster.lua` 的 `tick`、
  `self_mods/tome-magecraft/data/talents/pool.lua:29-55`；引擎 cnt 增加在
  `vendor/t-engine4/engines/te4-1.7.6/engine/interface/PlayerRest.lua:47-55,72-85`。
- 固定結界保存施法座標、zone、level、radius、remaining；離開範圍移除附身增益，
  仍存活的結界在有效 tick 判定位置後重新套用。這不是跟著玩家移動的光環：
  `self_mods/tome-magecraft/data/lib/resolver.lua:42-68,89-93`。
- 安全重刻先檢查沒有 pending、死亡或十格內敵人，再更新配方並扣一回合：
  `self_mods/tome-magecraft/data/lib/state.lua:123-146`。UI 與施術共用唯讀 `State.profile`，
  納入起源、親和、控制與禮裝修正：`self_mods/tome-magecraft/data/lib/state.lua:113-119`。

## 正式開通、研究與擊殺歸屬

- 出生／換圖只做 migration，不自動開通。正式入口是學院導師；先有冒險資格，
  選定不可重抽的起源，再付金幣或精質。`State.open` 是底層資料操作，不應作為玩家免費解鎖入口：
  `self_mods/tome-magecraft/hooks/load.lua` 的 `migrate`；
  `self_mods/tome-magecraft/data/lib/progression.lua:36-44,85-103`。
- 研究 ledger 保留純資料；`status` 驗證所在區域、已開通、前置、材料、金幣、
  有效配方多樣性及擊殺；`claim` 通過後才扣款解鎖。低先天回路以 `od_bonus` 增加可用容量，
  不重抽先天值：`self_mods/tome-magecraft/data/lib/progression.lua:119-153`。
- 成功空放不代表有效研究。攻擊以實際敵對格命中標記；支援要求六格內可見且有 LOS 的敵人，
  並確有治療、淨化、散熱、位移或新增益；同配方只記一次。
  `self_mods/tome-magecraft/data/lib/progression.lua:70-77`、
  `self_mods/tome-magecraft/data/lib/resolver.lua:71-122`。
  `effective` 是 addon 定義的研究門檻，不等同每種傷害都已扣生命。
- 引擎 `resolveSource` 只有在 `summoner_gain_exp` 且有 summoner 時才遞迴歸屬；
  死亡入口也可能因復活而未真正死亡：
  `vendor/t-engine4/modules/tome/mod/class/Actor.lua:3118-3124,3149-3168`。
  addon 的 `superload/mod/class/Actor.lua:die` 在原死亡流程之後才記真正敵對死亡，
  排除被擊殺的召喚物，讓普通地城及從者代殺能提供研究進度。
  維護點：`self_mods/tome-magecraft/superload/mod/class/Actor.lua:7-17`。
- 正式死亡記帳呼叫 `recordDeath(owner, victim)`：以死者的純值
  `magecraft_death_credited` 防重複，以主人的持久 `progression.encounter_sequence` 產生
  `death:N`，跳過已存在的 ledger key；成功記帳後才更新序號與死者旗標。
  不使用會在讀檔重新分配的 actor UID，因此新敵人即使與舊敵 UID 重號仍可計入：
  `self_mods/tome-magecraft/data/lib/progression.lua:55-68`；
  UID 重配證據：`vendor/t-engine4/engines/te4-1.7.6/engine/Entity.lua:213-218`。

## NPC 回呼、清單快取與 Party 持久化

- **會隨 Entity 存檔的函式不得捕捉外部 local upvalue。** Entity 建立在 cheat 模式執行
  `checkForUpvalues`，遞迴以 `debug.getupvalue` 找到 closure 即報錯；
  設 `_no_upvalues_check` 只略過檢查，不是解決存讀檔問題：
  `vendor/t-engine4/engines/te4-1.7.6/engine/Entity.lua:114-115,168-180`。
  官方 Projectile 也明示讀檔後 upvalue 不再可用、必須重建函式：
  `vendor/t-engine4/engines/te4-1.7.6/engine/Projectile.lua:67`。
  因此 NPC `on_act` 在函式內 `require`，召喚物 `on_die` 從 `_G.__magecraft` 取服務；
  每隻 actor 的變量存 `self` 欄位。參考
  `self_mods/tome-magecraft/data/general/npcs/magecraft.lua` 的 `BASE_MAGECRAFT_HUMAN.on_act`、
  `self_mods/tome-magecraft/data/lib/summoning.lua` 的 `spawn`。
  即時投射 callback 不寫入 Entity，不能把同一限制誤套到所有暫時 closure。
- `Entity:loadList` 按檔案與 `no_default` 快取已編譯函式；在同一遊戲程序改檔不保證重新讀磁碟。
  `loaded`／`ignoreLoaded` 控制本次清單去重，與編譯快取是兩回事：
  `vendor/t-engine4/engines/te4-1.7.6/engine/Entity.lua:1194-1211`。
  `load()` 共享 res／loaded，執行後才發 `Entity:loadList` hook：
  `vendor/t-engine4/engines/te4-1.7.6/engine/Entity.lua:1249-1269`。
  修改 NPC／物件清單後驗證應啟動新程序；不可把既有 session 的舊清單當新碼結果。
  地圖注入維護點：`self_mods/tome-magecraft/hooks/parts/world.lua`。
- `Party:addMember` 將 actor 放入 `members` 與 `m_list`，預設會轉成 `PartyMember`；
  Game 存檔明確包含 party：`vendor/t-engine4/modules/tome/mod/class/Party.lua:46-84`、
  `vendor/t-engine4/modules/tome/mod/class/Game.lua:744-747`。
  臨時使魔 `temporary_level=true` 在離層時移除；`keep_between_levels` 也參與判斷目前控制者是否需切回：
  `vendor/t-engine4/modules/tome/mod/class/Party.lua:123-142`。
- 從者使用正常 Party 物件圖及 `member.summoner == owner` 辨認主人；UID 僅供觀測。
  Entity 載入會重新分配 UID，不能拿舊數字作唯一持久關聯：
  `vendor/t-engine4/engines/te4-1.7.6/engine/Entity.lua:213-218`；
  `self_mods/tome-magecraft/data/lib/summoning.lua` 的 `find`、`rebind`。
- 永久契約保留 Od 容量；`State.resourceLimits` 扣 `reserved_od`，解除／死亡只還容量，
  不返還 Od 或材料。令咒、契約與寶具充能保留在 `actor.magecraft.summoning`，
  actor 本體由 Party 保存，不重建假從者：
  `self_mods/tome-magecraft/data/lib/state.lua:49-63`、
  `self_mods/tome-magecraft/data/lib/summoning.lua` 的 `contract`、`dismiss`、`resupply`、`commandSeal`。
  限時使魔獨立限制一隻、支付單次術式 Od，未採永久容量供給；疾風型的偵察使用 `EFF_SENSE` 與
  `EFF_SENSE_HIDDEN`，維護點為同檔 `resolve`。

## 視聽層、粒子執行緒與清理

本節是新增視聽工作的原始碼接縫；先前機制測試、完整 Game 往返或 v0.9 完成紀錄，
不能直接當作這批粒子、音效及清理改動的驗收。人眼尚未確認畫面與提示可辨識度。

- `visuals.lua` 統一 `emit`、`trace`、`attach/detach`、`ground/removeGround` 與音效。
  trace 只提供光跡，不延遲既有 `project` 傷害；粒子 handle 不可參與命中／研究條件：
  `self_mods/tome-magecraft/data/lib/visuals.lua:1-40`。
- 粒子定義先在 Lua 主環境載入以取得 metadata，再由 `core.particles.newEmitter` 接收
  序列化 args 與粒子檔。`nativeparticlethread` 中應使用引擎注入的 **`tile_w`／`tile_h`**，
  不讀主 VM 的 `engine.Map`／`game`，也不假設可 `require` 遊戲類別。
  本地可複驗注入與 native emitter 入口：
  `vendor/t-engine4/engines/te4-1.7.6/engine/Particles.lua:66-79,99-115`。
  C 層執行緒實作不在本地；三支 addon 定義只用傳入純值、數學與 rng：
  `self_mods/tome-magecraft/overload/data/gfx/particles/magecraft_seal.lua`、
  `self_mods/tome-magecraft/overload/data/gfx/particles/magecraft_sparks.lua`、
  `self_mods/tome-magecraft/overload/data/gfx/particles/magecraft_trace.lua`。
- `Map:particleEmitter` 回傳的是 Particles 物件，並登記進 map 的 `particles`／`z_particles`。
  `removeParticleEmitter` **只把目前陣列 index 加入延遲 queue**，未即時刪除；
  `removeParticleEmitters` 排序後倒序 `table.remove`，不會替呼叫端去重。
  同一 handle 在 flush 前重複加入 index 可能誤刪別的粒子，因此清理須冪等：
  `vendor/t-engine4/engines/te4-1.7.6/engine/Map.lua:1403-1450`。
- `removeGround` 先用 `magecraft_removed` 防重複，把 `args.loop` 改 false，
  再 `dieDisplay()` 停 native emitter，最後向指定 map 排入移除。
  `args.loop=false` 本身不會更新已捕捉 `persistent` 的執行緒；停止依靠 `dieDisplay`：
  `self_mods/tome-magecraft/data/lib/visuals.lua:42-49`、
  `vendor/t-engine4/engines/te4-1.7.6/engine/Particles.lua:140-143`。
  換圖時務必傳舊 map，不能在新 map 上移除舊 handle。
- 角色狀態光環用 `Entity:addParticles`／`removeParticles`；後者刪除 actor 登記並 `dieDisplay`：
  `vendor/t-engine4/engines/te4-1.7.6/engine/Entity.lua:251-258,290-293`。
  addon 把 handle 放在 `eff.visual`，由 activate／deactivate／on_die 配對管理：
  `self_mods/tome-magecraft/data/lib/effect_visuals.lua:18-49`。
  引擎真正死亡流程會呼叫各效果 `on_die`：
  `vendor/t-engine4/modules/tome/mod/class/Actor.lua:3195-3199`。
- 固定地面標記以 `ground(..., loop=true)` 持續，不能期待動畫自行結束。
  結界到期／替換由 resolver 清理；施法者死亡由 Actor superload 清理；
  敵人燃爆在引爆、重設預警及 NPC on_die 清理。
  維護點：`self_mods/tome-magecraft/data/lib/resolver.lua` 的 `tickField`／`support`、
  `self_mods/tome-magecraft/superload/mod/class/Actor.lua` 的 `die`、
  `self_mods/tome-magecraft/data/general/npcs/magecraft.lua` 的 `on_act`／`on_die`、
  `self_mods/tome-magecraft/data/talents/enemies.lua` 的 `MAGECRAFT_ERUPTION`。
- `Game:leaveLevel` superload 在原流程前遍歷舊層 entities，清掉預警與結界 handle／資料、
  移除附身結界效果，最後 flush 舊 map 的移除 queue。
  這個接縫早於舊層存到 memory／disk 或 map close，Party 移出也在原 Game 流程內：
  `self_mods/tome-magecraft/superload/mod/class/Game.lua:6-28`、
  `vendor/t-engine4/engines/te4-1.7.6/engine/Zone.lua:877-900`、
  `vendor/t-engine4/modules/tome/mod/class/Game.lua:844-867`。
  僅在換圖完成後清理新 map，無法保證舊持久區域不殘留 loop。
- `actor.magecraft` 維持純資料。固定結界只存座標、半徑、回合、元素效果等值；
  map handle 放 `actor.magecraft_field_visual`／`actor.magecraft_blast_marker`，
  actor 光環放 `eff.visual`，不塞進配方、pending 或研究 ledger。
  **純資料之外不代表自動排除存檔**：一般 actor 欄位仍遵循前述 `class:save` 路徑；
  持續效果在存讀檔後是否正確重建、能再次清理，須用新版視聽 probe 另驗。
- 自動化可驗檔案、emitters、效果／死亡／換圖清理與錯誤日誌，入口為
  `tools/probes/magecraft_visuals.lua`、`tools/probes/magecraft_effect_visuals.lua`。
  無頭探測成功不能證明幾何外觀、亮度、遮擋、音量及節奏合適；截圖供使用者判斷。

## UI 與快捷列限制

快捷列顯示直接讀靜態 talent 定義的 `t.name`，冷卻、持續、不可用與一般狀態皆相同：
`vendor/t-engine4/engines/te4-1.7.6/engine/HotkeysDisplay.lua:120-134`；
滑鼠提示標題也讀同一欄：
`vendor/t-engine4/engines/te4-1.7.6/engine/HotkeysDisplay.lua:217-221`。因此 8 個泛用槽可以讓 `info()` 動態描述配方，
但快捷列名稱仍只能是「術式槽 N」。真正術式名應放在刻印盤與 info，不值得為此 superload 快捷列。

## 驗收邊界

- 純函數測試可證明配方、過熱閾值與 state migration，不證明引擎回呼真的觸發。
- `lint` 只證明 Lua 可編譯與 init 欄位正確。
- `verify.sh` 證明載入與 selfcheck；要宣稱詠唱、中斷、存讀檔與傷害有效，
  仍需相應 `playtest.sh probe` 文字斷言。存檔至少要跨真正儲存／讀取往返，不能以複製 table 代替。
- 投射驗收需區分：中心／範圍格命中、前方 actor 攔截、牆阻擋、自身／友方排除、rider 與傷害同 actor，
  以及過熱自傷不中斷詠唱。休息需覆蓋敵人在場拒絕、不耗回合的 start/check 不回復、實際休息回合回復，
  並分別覆蓋一般區域與荒野，以及荒野施術拒絕且不扣 Od。
- 成長／召喚另須驗證正式未開通角色、付費研究與重複拒絕、有效支援／使魔進度、
  從者跨區及真 ZIP 讀檔、容量保留／死亡釋放、令咒永久消耗、七職主動技與寶具。
  世界入口、NPC清單與物件消耗需在新引擎程序驗證；測試用直接函式呼叫不能代替所有玩家入口。
- 完整 Game ZIP 往返入口為 `tools/probes/magecraft_game_load.lua`（參數 `save`／`check`），
  分別執行 `magecraft_game_save.lua` 與 `magecraft_game_check.lua`。
  它呼叫真 `saveGame`、`Savefile:loadGame`，換掉全域 Game 後跑 delay／prerun／run，
  再於下一次 console 往返檢查新的玩家／從者物件、研究材料、供給、令咒與可操作性。
  引擎對照：`vendor/t-engine4/engines/te4-1.7.6/engine/Module.lua:1107-1125`。
  這是**同一 OS 程序中的完整 Game 重載**，不是關閉引擎後另起 OS 程序；
  11 項檢查的當次輸出與版本仍須另附，不可外推成所有存檔情境通過。
- 本頁是原始碼事實與實作選擇，**不是測試通過紀錄**；畫面、手感與平衡仍交使用者驗收。
