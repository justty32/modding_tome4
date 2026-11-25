# SESSION-LOG — 進度日誌 hub

只放還沒完成的活狀態。完成的不留在這裡；完成後濃縮到對應工作流的 landed/archive、release note、或 git log。

待使用者親自做/驗證的事放 [WAIT_USER.md](WAIT_USER.md)。

建議單一 `session-log.md` 保持短小，只為「下一個 session 接得上」。若超過 50 行，刪舊留新，或按工作流/主題拆檔。

## 最新進度

- **2026-11-25 多 agent 編制上線（公司 WSL）；第 0 步：把這台的無頭驗證鏈做通**
  - 使用者同意了編制與「先只開 `tools`」的順序。分工在 [org](org/README.md)，aos 設定在 [aos](aos/README.md)。
    掛著的席位：`main`、`tools`。
  - 已完成：行尾統一 LF（`.gitattributes`）；套件由使用者裝好；`tools/lint.sh tome-magecraft` 在這台跑過。
  - `tools` 席位要依序做完四件：① 解出引擎真相層 `vendor/t-engine4/`；② 用 `vendor/t-engine4-src-1.7.6`
    在 repo 外編無頭引擎；③ 受限啟動工具（Xvfb、資源上限、重工作鎖）；④ 用一個已知會過的 addon
    跑通 lint 到 verify，並量記憶體峰值（上限的數字要靠它調）。一次只派一件，做完對過證據再派下一件。
    ① **完成**（2026-11-25）：engine、tome、gfx 三包解完（452M），中途中斷過一次、續跑解完；兩輪冪等重跑 exit 0。
    這批（org 文件、`.gitattributes`、`fetch-vendor.sh`）過了兩輪 Opus 獨立檢查，已提交、未 push；報告在
    `/tmp/aos/modding_tome4/main/review-round{1,2}.md`（重開機會清掉）。
  - **接手點（main）**：
    - ② **完成**：引擎在 `~/.local/share/tome4-headless/`（`t-engine64` 加 `game` symlink，可當 `TOME_GAME_DIR`），
      編譯峰值 387MB、Xvfb 試起到主選單、峰值 332MB（證據 `/tmp/aos/modding_tome4/tools/build-engine-flags.log`、`engine-smoke.log`）。
      發現：`--no-web` 擋不住連線，試起時連上了 `profiles.te4.org` 並送出取新聞的請求；之後一律靠 scratch 的 `disable_all_connectivity`。
    - 順序改成先 ④ 再 ③（啟動器要包的就是 verify，先量到峰值）。④ **完成**：`TOME_GAME_DIR=~/.local/share/tome4-headless`
      跑 `tome-magecraft` lint 50 Lua 過、verify 11 項 selfcheck 全過（exit 0），峰值 231MB、無 OOM，log 無 `profiles.te4.org`
      （`/tmp/aos/modding_tome4/tools/verify-step4.log`、`verify-step4-connectivity.log`）。
    - 這批（fetch-vendor 訊息小修、tools notes、試起例外與照抄指令）過了兩輪 Opus 檢查，已提交。
    - 下一步：③ 受限啟動器，開工信草稿 `/tmp/aos/modding_tome4/main/letter-phase0-3.md`（含每種情況表；
      順帶請 `tools` 修 `notes.md:17` 的過時句與 `:49` 的 `bash -n` 存證）。
    - 給使用者的數字：遊戲上限 3G，實測 verify 231MB、試起主選單 332MB；編譯上限 4G，實測 387MB。要不要調由使用者決定。
    - 留待以後：`AGENTS.md`、`tools/README.md` 超過 8192 bytes；`.fetch-vendor-*.state` 日後另批移到
      `vendor/.fetch-vendor-state`（`tools` 的建議）；Fresh clone 一節與 `docs/knowledge/README.md` 寫死家機路徑
      （等編引擎跑通，把「這台從零做起」寫成獨立一頁，`AGENTS.md` 只留連結）。
  - 之後：開 `dev` 與 `review`，第一批拿下面的「addon 升格 dist」；做完寫一份回顧。
    使用者聽完這條路線（第 0 步四件 → 開 `dev`／`review` → 升格六個 addon）說「好，持續做。」（2026-11-25）
  - 公司 WSL 每天 16:55 統一 push（clock `mod-tome4-daily-push`，規矩在 [routines](workflows/routines.md)）。

- **2026-10-10 Magecraft v0.10：今天收尾，實玩回饋留待下次**
  - 網頁展示視覺已接受；殘留專項回歸 24/24 PASS。音效與實玩手感待使用者確認，見 [WAIT_USER](WAIT_USER.md)。
  - 源碼、版本化成品、展示與歷史／末輪驗證：[SOURCE](../self_mods/dist/addons/tome-magecraft-0.10.0/SOURCE.md)、[完整計畫](workflows/plans/magecraft-complete.md)。
  - 收尾抽出效果視聽 wrapper／載入自檢，維持行為；現 50 Lua，套件及正式部署逐檔一致。
  - 使用者已授權全部 commit／push；提交結果以 git log 與 origin/main 為準。
  - 審閱頁可用 `python3 docs/html/magecraft-review/serve.py` 重開；未開真桌面遊戲。

> 2026-08-01 完成並已移除的項目：重整、工具拆檔、女巫職業、agent 驅動工作流、
> visuals-and-sounds 拆檔、witchwood 實機驗證、runewright 特效稽核。見 git log。
> **這裡只留還沒完成的。**

- **暫停與延後的 addon**（fall-from-heaven、orario、director v0.2、女巫森林變體）：原樣搬到
  [addon-dev/session-log](workflows/addon-dev/session-log.md) 的「暫停與延後的 addon」。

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
| addon-dev | [workflows/addon-dev/session-log.md](workflows/addon-dev/session-log.md) | 見上方升格批次；暫停與延後的 addon |
| agent-driving | [workflows/agent-driving/session-log.md](workflows/agent-driving/session-log.md) | 共用檔擴充點未實作、模板未實跑（orario 已暫停） |
| feature-dev | [workflows/feature-dev/session-log.md](workflows/feature-dev/session-log.md) | 無 |
| refactor | [workflows/refactor/session-log.md](workflows/refactor/session-log.md) | 無 |
| investigation | [workflows/investigation/session-log.md](workflows/investigation/session-log.md) | 無 |
