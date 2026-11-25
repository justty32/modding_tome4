# 對 aos 本身的意見

← [wf/aos](README.md)｜規矩見 [org](../org/README.md) 的「aos 本身的問題」

一項一條：發生什麼（附證據的路徑）、代價、有的話附建議。累積在這裡，使用者說可以寄才整份寄給 `eca-aos`。寄出去的項目從這裡拿掉。

## 還沒寄的

- **subagent add 的 `mem_total_mb`、`procs_total` 靜默不生效**（2026-11-25）：`main` 用 `subagent add` 掛 `tools` 時給了這兩個上限，`add` 的回覆只說 added，沒有提醒；要另外看 `procs_state.json` 才看得到 `limits_ignored`。代價：org 文件一度寫成「有 cgroup 後盾」，被獨立檢查抓到。建議：`subagent add` 的回覆在有 `limits_ignored` 時印一行警告；或說明這台 daemon 要怎樣才有 cgroup。

- **`/mnt/c` 上的工作區與行尾**（2026-11-25，不是 aos 的缺陷，但別的專案會遇到）：`/mnt/c` 上由 Windows git 簽出的工作區是 CRLF，WSL 上的 agent 會跑不動 bash 腳本、提交時把 CRLF 寫進 repo。這個 repo 用 `.gitattributes`（`* text=auto eol=lf`）解掉；轉換後索引記的檔案大小還是舊的，`git status` 會把全部檔案列成已修改，要 `git update-index --refresh` 才會更新（`git add -u` 也行，但會把別的修改一起加進暫存區）。建議：org 範本的 `places.md` 或知識庫的 troubleshooting 提一句。
