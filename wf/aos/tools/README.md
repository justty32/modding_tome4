# 本專案的受限 aos 工具

`tome_guard/` 包裝 `tools/guarded.sh`，只開 lint、verify、playtest 的固定入口，不收 shell 程式碼；不提供直接 lua 子命令，但 do 可操作 Lua console，非程式碼隔離。部署由 main 掛到沒有 shell 的席位，不在這裡改席位定義。

參數範例：`{"operation":"lint","args":["tome-magecraft"]}`、`{"operation":"playtest","args":["start","tome-magecraft","--cheat","--birth","default"]}`；後續 `probe state` 與 `stop` 仍用同一工具。

工具部署時必須設定 `/tmp/` 下各席位獨立 `TOME_GUARD_ROOT`，未設直接失敗，不猜測不存在的席位環境變數。不接收呼叫參數指定其他席位的 state。使用者有 shell 或能寫工具原始碼時，這不是安全隔離；資源邊界是 systemd cgroup，網路停用則是引擎 scratch 設定與 log 偵測，不是 network namespace。

完整時間預設、退出碼與清理方式見 `tools/README.md`。`tools_def check` 用 help 範例，不啟動遊戲。
