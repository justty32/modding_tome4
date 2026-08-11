# 6 驗收 — 逐技能測過，再交給人眼

← [class-and-talents](README.md)

```text
Done when: 每個天賦都被單獨測過、聯動矩陣每一格都被測過、
           使用者在真桌面看過圖示與特效並表示可以
```

## 誰寫測試計劃

**設計者寫，在階段 1 就寫完，跟設計一起被審核。不交給 DeepSeek。**

理由是利益衝突：讓實作者定義自己的及格線，它會寫出「它剛好會過」的標準。
而且測試計劃是**設計意圖的表述**——「這個天賦應該讓什麼數字動起來」，
那是設計問題，不是實作問題。

所以每個天賦的「驗收探測」欄位在設計文件裡就存在
（見 [01-design.md](01-design.md)）。到了這一階段，我只是把它跑一遍。

DeepSeek 在測試上的角色是零。它連 repo 都讀不到。

## 三層，越後面越貴也越真

| 層 | 指令 | 證明 | 證明不了 |
|---|---|---|---|
| 1 載入 | `tools/lint.sh` + `tools/verify.sh` | 天賦註冊成功、無 Lua Error | 天賦做的事對不對 |
| 2 行為 | `tools/playtest.sh` 逐技能 | 學得到、放得出、數字真的動 | 好不好玩、好不好看 |
| 3 人眼 | `tools/run.sh`（真桌面，**要先問**）| 手感、平衡、圖示、特效 | — |

前一層過不代表下一層會過。這是 [addon-dev](../addon-dev/README.md) 既有的分層，
本階段只是把第 2 層講細。

## 第 2 層：逐技能怎麼跑

起手式：

```bash
tools/playtest.sh start <addon> --cheat --birth <race>/<subrace>/<class>/<subclass>
tools/playtest.sh probe logmirror     # 先裝，之後每條遊戲訊息都變純文字
tools/playtest.sh probe talents       # 看起手天賦與剩餘點數
```

**每個天賦至少三條斷言**，缺一條就不算測過：

| 斷言 | 怎麼測 |
|---|---|
| 學得到 | `probe learn T_XXX` → `probe talents` 出現 `T_XXX=1` |
| 放得出去 | 主動技用 `lua` 呼叫 `forceUseTalent`，回傳不是 nil 且沒有 Lua Error |
| **有可觀測效果** | 照設計文件那一欄的預期：`probe state` 的數字動了／`probe attack` 的傷害變了／`logmirror` 出現預期訊息 |

第三條是重點。「放得出去」只證明它沒炸，證明不了它有用。
2026-07-10 盧恩術士那三個 bug 全是「放得出去但沒作用」。

看不到的內部狀態**不要猜**——在實作裡塞暫時的 `print("[CP] ...")`，
跑一輪用 `playtest.sh log` 撈出來，看完刪掉再重跑 lint + verify。

### 分模式的額外斷言

| 模式 | 加驗 |
|---|---|
| `sustained` | 開得起來、關得掉、關掉後加成真的消失（`probe state` 前後對照）|
| 互斥的姿態／戰歌 | 開第二個時第一個**自動關掉**（`sustain_slots`，`M/mod/class/Actor.lua:6426`）|
| 召喚 | `probe actors` 看得到召喚物、陣營對、`checkMaxSummon` 真的擋得住第 N+1 隻 |
| `passive` | 學前學後 `probe state` 有差；**遺忘後差值收得回去**（被動靠 `talentTemporaryValue`，沒收乾淨就是永久幽靈加成）|
| 地面區域 | `probe map` 或 `logmirror` 證明區域內敵人真的每回合掉血 |

## 聯動測試

設計文件的「聯動矩陣」每一格 = 一條獨立驗收項。跑法一律是**前後對照**：

```text
1. 只學 A，記下基準值
2. 加學 B
3. 重測 A，數值必須照設計文件說的那樣變
```

例如「高級精魂降低精魂技能冷卻」：
`lua 'print(game.player:getTalentCooldown(...))'` 學 B 前後各一次，
差值要對得上設計文件寫的百分比。

**沒有聯動矩陣的樹，這一步就是空的**——那代表設計階段沒寫，退回階段 1 補。

## 第 3 層：真桌面審查（圖示與特效）

特效是動的，截圖審不了；圖示在快捷列上長什麼樣，也只有實際看才知道。

**這一步一定要先問使用者**（[AGENTS.md](../../../AGENTS.md) 鐵律 1：
絕不擅自在真實桌面跑 `t-engine64`）。

流程：

1. 我先把 addon 佈署到真 home：`tools/deploy.sh <addon>`（不帶 `--home`）。
   `verify` / `playtest` 用的是拋棄式 scratch home，不跑這一步使用者的遊戲裡什麼都沒有。
2. 準備一個**已經學滿的審查角色**（兩條路，見下）。
3. 問使用者要不要現在看。得到同意才跑 `tools/run.sh`
   （它帶 `--no-steam`；從 Steam 開會 SIGSEGV，與 addon 無關）。
4. 使用者自己逐個點技能看特效、看圖示，把意見寫回設計文件——
   回到 [02-review.md](02-review.md) 的循環。

### 審查角色怎麼準備

| 路 | 做法 | 狀態 |
|---|---|---|
| A | 我在 scratch home 用 playtest 建好、學滿，再把存檔複製到真 home 的 `~/.t-engine/4.0/tome/save/` | **⚠️ 待複驗**——沒試過跨 home 複製存檔會不會被拒。第一次走這個流程時要驗，結論寫進 `docs/knowledge/` |
| B | 使用者自己開遊戲，用 `tome-autobirth` 快速建角，再找 `tome-talent-tutor` 的技藝導師免費學走整個職業的技能樹 | 現成可用，不依賴任何未驗證的機制 |

**先走 B**。A 比較省使用者的手，但在複驗過之前不要當成方案。
B 還缺一塊：導師只送技能樹，不送天賦點——要看滿級特效還得補點數。
這是 talent-tutor 的一個自然擴充（「給我一些天賦點」），要做的時候另開 feature-dev。

## 收尾清單

- [ ] `playtest.sh stop` 跑過（否則遊戲留在背景）
- [ ] 所有 `TEMP-DEBUG` 的 `print` 已移除，移除後重跑過 lint + verify
- [ ] `tools/deploy.sh <addon>` 跑過真 home
- [ ] 新學到的引擎事實寫進 `docs/knowledge/`，附 `檔案:行號`
- [ ] 需要人眼的部分登記進 [WAIT_USER.md](../../WAIT_USER.md)
- [ ] 本工作流的 `session-log.md` 更新到「現在卡在哪一階段」
