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
    ① **完成**（2026-11-25）：engine、tome、gfx 三包解完（452M）；兩輪冪等重跑 exit 0。
  - **接手點（main）**：
    - ①②④ 與 org 文件已提交並 push（`157b98a`、`b331f69`，2026-11-26 使用者說「push吧」）。
      ② 引擎在 `~/.local/share/tome4-headless/`（可當 `TOME_GAME_DIR`）；`--no-web` 擋不住連線，一律靠 scratch 的 `disable_all_connectivity`。
    - ③ **完成並提交**：受限啟動器 `tools/guarded.sh`（加 `tools/lib/guard-*.sh`）、aos 工具 `wf/aos/tools/tome_guard/`、情況表 `tools/tests/guard/`
      （22 列全 PASS，真 aos 三項成功）；兩輪 Opus 檢查，第二輪「通過但有小問題」。第 0 步四件全部完成。
    - 第二輪留下的 N1–N7：`tools` 已修（2026-12-01 `DONE`；N1 只改標示為 `arbitrary_exec:true`，`do`／`--cheat` 行為未改），
      最終版情況表 36/36 PASS、真 aos 三項成功（`/tmp/aos/modding_tome4/tools/review-v6/`）。獨立檢查「通過但有小問題」，已提交；剩 4 條低級（`guarded.sh:41-45` 極小競態、`--help` 經 xdotool 的措辭、`tools/README.md:179-183` 過期、cancel 回報碼）已寄 `tools`。
    - **等使用者（N1）**：playtest 的 `do` 能經 Lua console 跑 `io.popen`＝任意執行，能接上真桌面。選項：1 保留、靠規矩；
      2 aos 版拒絕 type／--cheat 或白名單鍵；3 另做 OS 隔離（namespace 換掉 `/tmp/.X11-unix`、藏 WSLg、斷網）。
      `main` 建議 1，並在開 `dev` 之前把 3 做成一件小工作。**沒有 shell 的席位用 `tome_guard` 之前要先有答案。**
    - **等使用者**：playtest 持鎖時間預設（`tools` 建議 1800 秒、硬上限 3600；等鎖 600；verify 300／600；lint 120／300），先照建議做、標提案。
    - 給使用者的數字：遊戲上限 3G，實測 verify 231MB、試起主選單 332MB、playtest 518–554MB；編譯上限 4G，實測 387MB。要不要調由使用者決定。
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
