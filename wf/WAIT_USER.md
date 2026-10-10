# WAIT_USER — 等待使用者的事

只列需要使用者親自做/驗證才能繼續的 open 項。完成即移除，不留完成清單。

常見類型：

- 實機或 UI 手動驗證
- 外部帳號、權限、下載、授權
- 本機環境變數或工具安裝
- 不能由 agent 代跑的指令
- 高風險操作的確認

## Open

- **要不要追 `tome-steamwitch` 的建角崩潰？**（2026-08-06 使用者實機撞到）
  `Lua Error: ActorTalents.lua:553: Learning unknown talent: nil`，
  來自 `data-steamwitch/talents/magic/mysticbirthright.lua:125` 的 `on_learn`
  去學 `T_SWX_TOUCH_OF_CLOTHO` 而它是 nil。**與本 repo 無關、也與 SDL 無關**
  （那次啟動用的是自帶 2.0.3）。已查明：三個 `SWX_TOUCH_OF_*` 就定義在同一個檔的
  第 26/56/87 行，比呼叫它的第 125 行還早，紙上讀起來應該要能用；`tome-zomnibus`
  沒有夾帶副本、`tome-steamwitch-zh` 只有一個 locale 檔。所以是**你那 45 個 addon 的
  載入期干擾**，要繼續查只能逐個關 addon 二分。**要不要花這個時間由你決定。**

- **★ 三份設計方案，兩題最關鍵的已拍板（2026-08-03），還剩細節待答**：
  1. ✅ **玩家是誰**（orario §4）：**B 同時代的另一名冒險者**。
  2. ✅ **三構想要不要合併**（orario §8）：**歐拉麗當試驗場**——先在歐拉麗做出 Falna，
     跑得通再抽成通用框架；organic-talents／crafting 的獨立實作先不動工。
  3. 待答：[生長式天賦](workflows/specs/organic-talents-design.md) §6：規模、「自我練習」怎麼累積
     （優先序排在 Falna 之後，不急）。
  4. 待答：[生產職業](workflows/specs/crafting-professions-design.md) §8：先做哪個職業、佔不佔天賦點
     （同上，不急）。

- **型月魔術 v0.10：網頁視覺已接受，待實玩手感與聽感**（2026-10-10）。
  使用者已看[本機審閱頁](http://127.0.0.1:8321/) 並表示 OK；頁面提供 4 段無聲錄影與 2 張截圖。
  另提過去移動數回合後特效殘留；本版已追加真引擎 24/24 PASS：142 次移動、離屏 3160ms 再返回，有限特效與到期狀態均自然清理，未重現。
  [頁面原檔](../docs/html/magecraft-review/index.html)。網頁展示已接受；實玩時請判斷六元素、詠唱／中斷／過熱、
  固定結界、敵人預警與七職從者／寶具的提示是否清楚、是否遮擋，以及節奏與平衡。
  **影片無音軌，聽感須在遊戲內確認**；真人遊玩仍用 `tools/run.sh`，不要從 Steam 啟動。
  v0.10 視聽實作及技術探測已完成：AV 198/198、journey 33、完整 Game 同程序與 OS 冷重啟各 13 PASS；
  Xvfb 真鍵盤 `1`＋`Return` 實際造成 35 傷害、消耗 18 Od。
  尚未操作使用者真桌面；網頁視覺已接受；實玩手感、聽感與使用者完整 addon 組合仍未驗。
  **v0.10.0 已版本化打包並明確部署**；[交付證據](../self_mods/dist/addons/tome-magecraft-0.10.0/SOURCE.md)。
  重構前收尾拆檔後來源、封裝與部署的 50 個 Lua 逐檔一致；追加殘留回歸 24/24 PASS。
  收尾重構後交付以 SOURCE 為準；本機安裝清單仍由 `~/notes` 側管理。
  見 [玩法與分版本驗證](../self_mods/tome-magecraft/README.md)、
  [本輪完成條件](workflows/plans/magecraft-complete.md)；不能以自動化 PASS 宣稱整體完成。

- **看一下演出系統的節奏**（`tome-director` v0.2）。**已 deploy。**
  2026-08-01 依實機回報改了兩件事：**演出不再吃回合**（原本一段過場跑掉幾千上萬回合，
  連中毒／冷卻／飢餓都被快轉；驅動器換成 `Game:registerTimer`，實測 `turns_spent=0`），
  **台詞改走 ToME 原生對話框**（左右立繪，停下來等你按 Enter，不必再猜停留時間）。
  跳過鍵順勢改成 **Escape**——Enter 要留給翻台詞。
  無頭測試：38 項自我驗證全過（21 + 台詞框 7 + 讀檔復原 6 + 跳過 4）。
  **要你判斷的是**：走位速度（預設每格 150ms）會不會太慢／太快、
  鏡頭切換順不順、台詞框擋不擋畫面。在 Lua console 打：
  ```
  game.director:play("demo")
  ```
  （入口從 `rawget(_G,"__tome_director")` 改成 `game.director`，好打多了。）

- **實機試玩女巫森林 `tome-witchwood`**。**已 deploy。**
  2026-08-01 修掉兩件實機回報的事：
  1. **守根人葛薇卡在入口**——她被生成在入口樓梯格上，而入口是地圖邊緣、
     往內只有一格寬的隧道；加上她有 `never_move`（推不動）又有 `can_talk`
     （撞上去變成開對話，走不到交換位置那條分支）→ 玩家被她的身體完全封死。
     已改成自己掃地圖找「離入口 2 格以上、八方至少 5 格可走、且把她當牆時入口到下樓梯仍通」
     的位置。連續 4 張隨機圖都放置成功。順手給了她 `invulnerable`（她跑不掉也不還手，
     死了任務就永久拿不到）。
  2. **樹沒有去背**——兩張樹貼圖滿佈亮洋紅色斑點。病因是「AI 生圖 + `magick -fuzz` key 背景」
     產出的是 1-bit alpha，殘邊清不掉、清狠了又把樹幹鑿成蜂窩。已改成從原版美術資產
     衍生（`swamptree2` / `tree_dark_alpha3` 色調位移成詛咒紫），alpha 乾淨、風格一致。
  3. **樹沒有疊在地面上**（第二輪回報）——貼圖 alpha 是對的，錯在分層：
     一格只畫一個 TERRAIN 實體，引擎不會自動鋪地面，所以樹的透明處露出黑底。
     已改成原版寫法 `image =`地面`+ add_mos =`樹（`forest.lua:76,153` 全是這樣）。
     已實機拍圖確認樹確實疊在林地上。
  **要你判斷的是**：新的樹好不好看（見對話裡的 before/after 對照圖，
  不喜歡就換 src 檔名重跑一行 magick，原版有 485 張樹可挑）、
  瑞文谷（Derth）西北 (23,15) 入口有沒有出現、任務能不能完整走完。



- **盧恩術士本輪唯一保留的人眼項：Thurisaz 命中特效位置**（2026-08-11）。
  遠端 `82b595d..6e0685d` 沒有修改圖片或其他美術資源；唯一碰到粒子相關程式的是
  `rw_thurisaz.lua`：`stone_spikes` 改在彈體實際停止格結算。若之後剛好開遊戲，確認石刺出現在
  實際撞擊格即可；不驗手感／平衡，也不阻擋發佈。

- **`Odyssey of The Summoner` 這個既有 addon 是壞的**，與本 repo 無關。
  它在 New Game 時必定拋 `EFF_EXHAUSTION` 重複定義的 Lua Error
  （`neka_therianthropy_summoner/timed_effects/fire-drake.lua:216`），桌面版一樣會炸。
  你的 `~/.t-engine/4.0/settings/addons.cfg` 已把它設為 false，目前不影響遊玩——**別再打開**。

- **`.teaa` 暫存 build 的發佈策略未定**。`build/` 下的自製 addon 與
  `sub_proj/zh_mods/build/` 的 18 個在地化 `.teaa` 都屬「暫存 build，未升格 dist」，
  哪天要一起決定發佈策略。
