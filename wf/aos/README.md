# aos — 本專案的 aos 執行設定

← [INDEX](../INDEX.md)｜分工 [org](../org/README.md)

這裡只放 aos 怎麼跑起來：席位的定義、本專案自己的 aos 工具。誰負責什麼、怎麼交接寫在 [org](../org/README.md)，這裡不重抄。

| 路徑 | 內容 |
|---|---|
| [defs/tools](defs/tools/README.md) | 工具鏈席位的定義：agent-fsm，腦 `sol` |
| `tools/` | 本專案的 aos 工具，由 `tools` 席位做；還沒有，第一支會是受限啟動器 |
| [feedback.md](feedback.md) | 對 aos 本身的意見，累積到使用者說可以寄才寄 |

## 樹的樣子

根 daemon 在 `~/aos-home/.stack`；本專案是它底下的子 daemon `mod_tome4`（`~/aos-home/.stack/procs/mod_tome4`）。`main` 與各席位都掛在 `mod_tome4` 上，所以互相寄信只要填對方的 agent 名。llm kernel 是根 daemon 上的 `llm`，全機共用；有哪些模型 pack 用 `aos-llm ls` 看。

## 做定義

- 用 `agent_def`：`new`（template `agent-fsm`，路徑 `wf/aos/defs/<席位>`），再用 `system`、`llm`、`tools` 三個 op 或檔案工具改那份抄本，最後 `check`。
- 系統文字從 [defs/tools/system.txt](defs/tools/system.txt) 抄，換掉席位名、角色卡路徑與暫存路徑；第 7 行「自己直接 xvfb-run 是例外」只屬於 `tools`，抄給別的席位時刪掉。它只說「你是誰、先讀哪些檔、always-on 的規矩」；職責寫在角色卡。
- 出廠的範本與別人的定義不手改。

## 掛席位

由 `main` 用 `subagent` 的 `add` 掛，所以席位算 `main` 的子 agent，佔它的名額（上限 4）。每次都帶這些：

| 參數 | 值 | 為什麼 |
|---|---|---|
| `def` | `wf/aos/defs/<席位>` | |
| `name` | 席位代號 | 信件的 `to` 就填這個 |
| `ws` | 不給（跟 `main` 同一個工作區） | 大家改同一份 checkout |
| `envs.AOS_LLM_KERNEL` | `/home/guanyu/aos-home/.stack/procs/llm` | agent-fsm 沒有它會直接停下（`LlmKernelMissing`） |
| `envs.DISPLAY`、`envs.WAYLAND_DISPLAY` | 空字串 | 公司 WSL：不讓席位啟動的任何程式接到真實桌面 |
| `envs.PULSE_SERVER` | `unix:/nonexistent` | 同上，音訊不通到 Windows 的喇叭 |
| `envs.SDL_AUDIODRIVER`、`envs.ALSOFT_DRIVERS` | `dummy`、`null` | 同上，遊戲的音訊走空裝置 |
| `limits.mem_total_mb`、`limits.procs_total` | `4096`、`512` | 整隻 agent 的後盾（cgroup）。公司 WSL 這台目前被列在 `limits_ignored`、沒有生效；吃資源的指令另外包 scope |

- 不要用 `limits.mem_mb`：它限的是位址空間（RLIMIT_AS），多執行緒的程式會在遠低於實際用量時失敗。
- 掛上之後看 `subagent` 的 `state`：如果 `limits_ignored` 列出了哪個鍵，代表這台 daemon 沒有 cgroup 可用，那個上限沒有生效，要照實記下來。
- 席位做完一批、短期內沒有下一批，就 `rm`（stack 會留著，下次用同一個 stack 掛回來）。
- 目前掛著誰：`subagent` 的 `ls`。

## 定時

`main` 在根 clock 上登記了一筆 `mod-tome4-daily-push`（cron `55 16 * * *`），每天 16:55 寄一封信到 `main` 的 queue，叫它做統一 push。規矩在 [routines](../workflows/routines.md)。這筆登記只存在這台機器的樹上；家機要自己登記 23:00。
