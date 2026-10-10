# SESSION-LOG — 進度日誌 hub

只放還沒完成的活狀態。完成的不留在這裡；完成後濃縮到對應工作流的 landed/archive、release note、或 git log。

待使用者親自做/驗證的事放 [WAIT_USER.md](WAIT_USER.md)。

建議單一 `session-log.md` 保持短小，只為「下一個 session 接得上」。若超過 50 行，刪舊留新，或按工作流/主題拆檔。

## 最新進度

- **2026-10-10 Magecraft v0.10：今天收尾，實玩回饋留待下次**
  - 網頁展示視覺已接受；殘留專項回歸 24/24 PASS。音效與實玩手感待使用者確認，見 [WAIT_USER](WAIT_USER.md)。
  - 源碼、版本化成品、展示與歷史／末輪驗證：[SOURCE](../self_mods/dist/addons/tome-magecraft-0.10.0/SOURCE.md)、[完整計畫](workflows/plans/magecraft-complete.md)。
  - 收尾抽出效果視聽 wrapper／載入自檢，維持行為；現 50 Lua，套件及正式部署逐檔一致。
  - 使用者已授權全部 commit／push；提交結果以 git log 與 origin/main 為準。
  - 審閱頁可用 `python3 docs/html/magecraft-review/serve.py` 重開；未開真桌面遊戲。

> 2026-08-01 完成並已移除的項目：重整、工具拆檔、女巫職業、agent 驅動工作流、
> visuals-and-sounds 拆檔、witchwood 實機驗證、runewright 特效稽核。見 git log。
> **這裡只留還沒完成的。**

- **2026-08-11 `tome-fall-from-heaven` 暫停**
  - 使用者已實機試玩並判定目前效果很差；大地圖、中層與戰術層後續全部暫停，
    不再列人眼驗收或近期開發項。

- **2026-08-11 `tome-orario` 暫停**
  - **玩家是誰**（orario §4）：**B 同時代的另一名冒險者**。C（自己眷族的團長）沒有另外採用。
  - **三構想要不要合併**（orario §8）：**歐拉麗當試驗場**——先在歐拉麗把 Falna 做出來、
    跑得通再抽成通用框架。[organic-talents-design.md](workflows/specs/organic-talents-design.md)
    與 [crafting-professions-design.md](workflows/specs/crafting-professions-design.md) 的獨立
    實作**暫不動工**，§6／§8 的細節問題留著但不急。
  - 使用者實機判定目前效果很差，Falna v0.5 與其餘內容全部暫停；不再列為下一步或待答項。


- **2026-08-01 `tome-director` v0.2：依實機回報大改，但還沒有任何劇情用它**
  - 讓 NPC 照腳本表演的可重用框架。38 項自我驗證通過、verify 8/8、已 deploy。
    指南在 [scripted-scenes.md](../docs/knowledge/scripted-scenes.md)，
    照抄範本在 `self_mods/tome-director/data/scenes/demo.lua`。
  - **v0.1 有兩個實機才看得到的病，都已修**：
    1. **演出跑掉幾千上萬回合**（v1 靠 `Player:act` + `useEnergy` 推回合，
       而回合推進沒有節流）。改成 `Game:registerTimer` 幀驅動，實測 `turns_spent=0`。
       `*.no_turn_cost` 那幾項斷言就是這個 bug 的回歸測試，別放寬。
    2. **台詞直接印在訊息列**，該用對話框。改走 ToME 原生 `mod.dialogs.Chat`。
  - 跳過鍵從 Enter 改成 Escape（Enter 要留給翻台詞）。
    入口從 `rawget(_G,"__tome_director")` 改成 `game.director`（xdotool 會吃掉底線）。
  - **下一步**：orario 的劇情要真的用它，才知道 step 種類夠不夠用。
    spec 的 v0.5 就是「第 1 卷走通」——那一期會驗出這套框架的真正極限。

- **2026-08-01 `tome-orario` v0.4 完成並修好入口（已 deploy）**
  - 市集三家店 + 三個眷族據點（hearth / loki / freya，各 2 NPC + 1 本 lore）+ 6 支對話。
    順手修掉巴別塔 `object_list` 為空（之前**完全不掉落物**）。
  - **實機回報「進不去眷族據點」已修**：三棟建築被畫成密閉 3x3 盒子，傳送門格周圍八格全是牆。
    漏掉的原因是當初用 `game:changeLevel()` 直接跳進去驗，從沒驗過「玩家走得到入口嗎」。
    → **教訓：新 zone 的驗收一定要包含一條 A\* 連通性斷言，不能只驗 changeLevel。**
    又因為 zone 是 `persistent`（整個 level 會存進 `.teaz`），光改地圖字串對現有存檔無效，
    所以另外加了進場遷移 hook。
  - verify **22/22**、六個方向 A\* 全部有路、真的逐格走進去又走回來。
  - **還沒做的是 v0.5「劇情框架」**——那才是 orario spec 的生死關，而且要先等使用者回答
    「玩家是誰」。

- **2026-08-01 延後：女巫森林的地板與樹要多樣化**（使用者決定「之後有需要再做」）
  - 現況只有 2 種樹 + 2 種地板，鋪一整張圖很重複。原版森林是用
    `nice_tiler = { method="replace", base={"TREE",100,1,30} }` 配 **30 個變體**
    打散重複感（`M/data/general/grids/forest.lua:72,75-77`）。
  - 使用者的打算是「讓 agy 多產出一些圖」。**動工前先讀這一段**：
    | | 需要 alpha？ | 用 agy 安全嗎 |
    |---|---|---|
    | **地板** | **不需要**（整格都是圖）| **安全，就交給 agy** |
    | **樹** | 需要 | **危險**——這正是剛修掉的 bug |
  - 樹的坑：agy 產出沒有 alpha，補 alpha 只能靠 `magick -fuzz N% -transparent`，
    而那條路產出的是 **1-bit alpha**：邊緣鋸齒＋清不掉的殘邊，fuzz 開大又把樹幹鑿穿。
    2026-08-01 兩張樹就是這樣壞的，最後改成從原版資產色調位移才乾淨。
    → **樹優先從原版 485 張衍生**（換 src 檔名重跑一行 magick 就是一棵新樹）；
    真要用 agy 就得檢查 `magick x.png -alpha extract -format '%[fx:int(w*h*mean)]' info:`
    有沒有半透明像素。細節見
    [visuals-and-sounds-parts/01](../docs/knowledge/visuals-and-sounds-parts/01-effects-api-and-pitfalls.md)。
  - 另外：加了變體就要把 `nice_tiler = false` 換成 replace 規則，否則新圖不會被用到。

- **本 repo 沒有 LICENSE**（重整時刪掉的那份是舊模板的「Private/internal-use template」，
  不是本工作的授權）。repo 是公開的，要不要補一份真的由使用者決定。

- **2026-08-11 addon 升格 dist 計畫（不再卡手感／平衡）**
  - 批次：runewright / runeisles / talent-tutor / relics / crafting / companions
  - 使用者決定所有職業的技能手感／數值平衡先不管，不再作為升格卡關。
    其他 5 個 verify.sh 綠燈即可升。
  - runewright 遠端 `82b595d..6e0685d` 沒有改美術資源；只有 Thurisaz 的
    `stone_spikes` 命中特效改在彈體實際停止格結算。這項可日後順手人眼確認，不阻擋升格。
  - 步驟：
    ```bash
    cd ~/repo/moddings/tome4
    for a in runewright runeisles talent-tutor relics crafting companions; do
      tools/lint.sh tome-$a && tools/verify.sh tome-$a
    done
    # 全綠 + 手感 OK 後，逐個 build 帶版本+SOURCE.md 落 self_mods/dist/addons/
    ```

## 各工作流 session-log

| 工作流 | session-log | open 摘要 |
|--------|-------------|----------|
| addon-dev | [workflows/addon-dev/session-log.md](workflows/addon-dev/session-log.md) | 見上方升格批次 |
| agent-driving | [workflows/agent-driving/session-log.md](workflows/agent-driving/session-log.md) | orario v0.4 由 pi 產出中 |
| feature-dev | [workflows/feature-dev/session-log.md](workflows/feature-dev/session-log.md) | 無 |
| refactor | [workflows/refactor/session-log.md](workflows/refactor/session-log.md) | 無 |
| investigation | [workflows/investigation/session-log.md](workflows/investigation/session-log.md) | 無 |

## 不屬任何工作流的進度

- **`vendor/` 2026-08-01 補齊了兩包**：`vendor/dlc/`（三包官方 DLC，338MB）與
  `tome-gfx.team` 的美術資產（331MB，解進 `vendor/t-engine4/modules/tome/data/gfx/`）。
  還原步驟寫在 [AGENTS.md](../AGENTS.md) 的「Fresh clone / 環境還原」，
  並已固化成 `tools/fetch-vendor.sh`（冪等、`--only` / `--force`）。**此項已完成。**
