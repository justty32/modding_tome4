# 組成魔術：資源、詠唱與中斷掛點

本頁記錄 `tome-magecraft` v0.3 實作時回 ToME 1.7.6 原始碼複驗的最小事實集。
目前 Windows vendor 保留為封裝檔，引用格式是 `封裝檔!內部路徑:行號`。

## Od 資源

- `defineResource` 會為每個資源產生 getter／increment／min／max 存取器；同 short name
  直接 assert，且 actor 建立時才依定義初始化資源欄位：
  `vendor/t-engine4-src-1.7.6/game/engines/te4-1.7.6.teae!engine/interface/ActorResource.lua:45-73,127-135`。
- 有 pool talent 的資源，getter 只有在 actor 已學該 talent 時才回實值，否則回 0：
  `...teae!engine/interface/ActorResource.lua:87-107`。所以「開通回路」必須同時學
  `T_MAGECRAFT_OD_POOL`。
- 資源自然回復由 `regen_prop` 每回合加值：
  `...teae!engine/interface/ActorResource.lua:185-195,202-210`。Od 要做到戰鬥中不自然回復，
  只需把 `od_regen` 留在 0；不必攔截戰鬥狀態。

## 不需 superload 的詠唱狀態機

把回呼放在玩家必定學會的隱藏 pool talent，即可覆蓋完整生命週期：

| 事件 | 可用掛點 | 原始碼證據 |
|---|---|---|
| 每個 actor 回合 | `callbackOnActBase` | `vendor/t-engine4-src-1.7.6/game/modules/tome-1.7.6.team!mod/class/Actor.lua:641-647` |
| 移動完成 | `callbackOnMove(moved, force, ox, oy, x, y)` | `...team!mod/class/Actor.lua:1388-1391,1519-1523` |
| 實際承受傷害 | 受擊者的 `callbackOnHit(cb, src, death_note)`，傷害在 `cb.value` | `...team!mod/class/Actor.lua:2999-3021` |
| 傳送 | `callbackOnTeleport` | `...team!mod/class/Actor.lua:1693-1701` |
| 休息開始／停止／是否繼續 | `callbackOnRest("start"/"stop"/"check")` | `...team!mod/class/Player.lua:1018,1031,1036-1037,1107` |

`callbackOnHit` 的名稱容易誤讀；這裡是在 `self:onTakeHit` 的傷害結算尾端由**受擊者**觸發，
不是攻擊者命中回呼。自傷若不應中斷詠唱，要在呼叫 `takeHit` 前後設短暫 guard。

多回合 pending cast 只保存 slot、recipe snapshot、目標座標與剩餘回合等純值；
`callbackOnActBase` 倒數，移動／傳送／受擊回呼清除 pending。這些資料跟 actor 一起存檔，
不用把函式或 talent 定義塞進存檔。

## UI 與快捷列限制

快捷列顯示直接讀靜態 talent 定義的 `t.name`，冷卻、持續、不可用與一般狀態皆相同：
`vendor/t-engine4-src-1.7.6/game/engines/te4-1.7.6.teae!engine/HotkeysDisplay.lua:120-134`；
滑鼠提示標題也讀同一欄：`:217-221`。因此 8 個泛用槽可以讓 `info()` 動態描述配方，
但快捷列名稱仍只能是「術式槽 N」。真正術式名應放在刻印盤與 info，不值得為此 superload 快捷列。

## 驗收邊界

- 純函數測試可證明配方、過熱閾值與 state migration，不證明引擎回呼真的觸發。
- `lint` 只證明 Lua 可編譯與 init 欄位正確。
- 要宣稱詠唱、中斷、存讀檔與傷害有效，仍需 `verify.sh` 加 `playtest.sh probe`。
