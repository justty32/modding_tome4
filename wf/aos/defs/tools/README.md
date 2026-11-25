# tools — 工具鏈席位的 aos agent 定義

職責、讀寫範圍、交接方式寫在角色卡 [wf/org/tools](../../../org/tools/README.md)，這裡不重抄。

2026-11-25 由 `agent_def new`（template `agent-fsm`）做出來。它是連結型的定義：格的程式不在這個夾，`fsm.json` 指回 `$AOS_HOME/lib/aos/apps/agent_fsm/`，所以這台機器要有 `AOS_HOME`，而且會跟著 aos 更新。

| 檔 | 跟出廠範本差在哪 |
|---|---|
| `system.txt` | 席位身分；開工前要讀的檔；公司機、信件、git 的規矩 |
| `llm.json` | `{"model": "sol"}`。參考值，以 [席位表](../../../org/README.md) 與角色卡為準 |
| `tools.json` | 出廠的 11 包，另外加一支 `tools_def`（做 aos 工具用） |
| 其他檔 | 跟範本一樣 |

改了這份定義要跑 `agent_def` 的 check。只想調掛著的那一隻，用 `subagent` 的 `tools`／`llm` 改它自己的那一份，不要改定義。怎麼掛見 [wf/aos](../../README.md)。
