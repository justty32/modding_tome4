# 東西放哪、什麼可以寫

← [org](README.md)

## 東西放哪

照順序往下問，第一個答「是」的就是它的位置。

| 問題 | 放哪 |
|---|---|
| 它是產品本身：addon 原始碼、工具鏈、引擎知識、漢化？ | `self_mods/`、`tools/`、`docs/`、`sub_proj/` |
| 它在講誰負責什麼、做完交給誰？ | `wf/org/`（入口與角色卡） |
| 它在講一類事情怎麼做，大家共用？ | `wf/workflows/` |
| 它是 aos 怎麼跑：席位的定義、本專案的 aos 工具？ | `wf/aos/` |
| 它是某個席位自己的筆記或長期產出？ | `wf/org/<席位>/notes.md`、`wf/org/<席位>/assets/` |
| 它是一次調查、設計或計畫的紀錄？ | `wf/workflows/investigation/findings/`、`wf/workflows/specs/`、`wf/workflows/plans/` |
| 它是還沒做完的事？ | [SESSION-LOG](../SESSION-LOG.md)；只有 `main` 寫，其他人寫在信裡 |
| 它是要問使用者的事？ | [WAIT_USER](../WAIT_USER.md) 或 user zone 的信；都經 `main` |
| 它是暫存：log、scratch home、截圖、草稿？ | `/tmp/aos/modding_tome4/<席位>/`（不進版控，重開機會清掉） |
| 它是證據要靠它重產的測試 driver 或 fixture？ | repo 裡（`tools/tests/` 等該席位的範圍），不放 `/tmp`。2026-11-25 到 26 之間機器重開，交給獨立檢查的整批證據連同 driver 一起消失（提案） |

`wf/` 只放要長期留的東西。還在動的（進度、等使用者的題目）不放 `wf/org/`。

## 寫入範圍只是約定

每張角色卡列了可以寫什麼、只能讀什麼。這是約定，不是牆：所有 agent 是同一個 Linux 帳號，檔案工具吃任何絕對路徑，shell 哪裡都去得了。拿掉一支工具不等於有了限制。

講一條限制的時候，說清楚是哪一層在擋：

1. **文字**（角色卡、系統文字）：agent 照著做才算數。
2. **工具裡的檢查**：走那支工具的人擋得住，旁邊開 shell 的人擋不住。
3. **作業系統**（cgroup、沙箱）：真的擋得住。

要寫別的席位的範圍，先寫信給那個席位。

## 開席位

- **什麼時候**：這份工作有自己的路徑，而且有要跨件留下來的規矩。兩樣都沒有，就只是一件一次性的工作，不是席位。
- **怎麼開**：`cp -r wf/org/seat wf/org/<席位>`，四段填好，建它需要的資料夾，席位表加一列；再照 [wf/aos](../aos/README.md) 做定義、掛 agent。開席位是新工作，使用者先同意。
- **關**：席位表那一列和角色卡在同一次變更裡拿掉；提交訊息寫它的路徑歸誰了。

## 定義指向角色卡

席位的系統文字只說：你是哪個席位；開工前先讀 [AGENTS.md](../../AGENTS.md)、[org 入口](README.md)、自己的角色卡與筆記；角色卡跟系統文字衝突時照角色卡。職責與路徑只寫一次，寫在角色卡。

## 共用資源

公司 WSL 的三條硬規矩（[org](README.md)）在這裡落成做法。每一項標了靠哪一層擋。

| 資源 | 規矩 | 靠哪一層 |
|---|---|---|
| 真實桌面（WSLg 的 `DISPLAY=:0`、`WAYLAND_DISPLAY`、PulseAudio） | 沒有人可以用。不跑 `tools/run.sh`，不把任何程式接上去。 | 席位掛上時 `DISPLAY`、`WAYLAND_DISPLAY` 清空、音訊導到 null（環境變數，程式連不上）；`main` 的 shell 靠文字 |
| 無頭遊戲（Xvfb 加引擎） | 只走 `tools/verify.sh`、`tools/playtest.sh`，它們自己開 Xvfb。沒有 shell 的席位經 `wf/aos/tools/` 的受限工具呼叫。例外：`tools` 建置引擎、做這些工具時可直接 `xvfb-run`，條件見[它的角色卡](tools/README.md)（提案）。 | 工具檢查；有 shell 的席位靠文字 |
| CPU／記憶體 | 遊戲每次 `MemoryMax=3G`、`CPUQuota=200%`、`TasksMax=256`；編譯引擎 `4G`、`400%`。一律包在 `systemd-run --user --scope --collect` 裡；scope 起不來就失敗，不降級成無限制。 | 作業系統（cgroup） |
| 重工作的名額 | 遊戲與編譯一次只跑一件，先拿鎖 `/tmp/aos/arena_cheater/locks/node.lock`；拿不到就等。這把鎖全機共用（arena_cheater、mecha-srpg 也鎖同一個檔），不要改路徑。 | 約定（`flock`）；所以要包進工具 |
| 跑一陣子但不重的指令（解壓大包、搬大量檔案） | 只包 scope（`MemoryMax=2G`、`CPUQuota=100%`、`TasksMax=64`），不拿鎖（提案；第一次解壓排鎖排了 9 分鐘沒排到，2026-11-25）。分不清算不算重，就當重的。 | 作業系統（cgroup） |
| playtest 的 state 目錄 | 每個席位自己一份：`TOME_PLAYTEST_STATE=/tmp/aos/modding_tome4/<席位>/playtest`。共用預設值會互相 `rm -rf`（[tools/README](../../tools/README.md)）。 | 工具檢查：經 `tools/guarded.sh` 時由它依 `TOME_GUARD_ROOT` 設（沒給 root 就拒絕）；直接跑腳本的人靠文字 |
| 模型 slot | llm kernel 全機 8 個；本專案同時掛著的席位最多 3 個（提案）。 | 文字 |
| git 的暫存區與提交 | 只有 `main`。其他席位只用唯讀的 git 指令。 | 文字 |
| `vendor/` | 唯讀（[AGENTS.md](../../AGENTS.md) 鐵律 3）。解壓只經 `tools/fetch-vendor.sh`。 | 文字 |
| 真實的 `~/.t-engine/4.0/addons/` | 這台沒有，也不要建。驗證一律用拋棄式 scratch home。 | 文字 |

- 上限的數字是使用者 2026-11-25 同意的起始值。第一次實跑量到記憶體峰值後，由 `main` 提調整、使用者決定。
- 席位掛上時另給整隻 agent 的 `mem_total_mb`、`procs_total`（cgroup）。**公司 WSL 這台 daemon 目前沒有套用**（`subagent state` 與 `procs_state.json` 顯示 `limits_ignored`，2026-11-25），所以那層後盾不存在，上限只靠每個指令自己包的 scope。不要用 `mem_mb`：它限的是位址空間，會讓多執行緒的程式在遠低於實際用量時失敗（arena_cheater 的實測，見它的 `wf/aos/README.md`）。
- 需要人眼、手感、聽感的驗收，這台不做；記進 [WAIT_USER](../WAIT_USER.md)。
