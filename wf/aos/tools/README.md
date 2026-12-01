# 本專案的受限 aos 工具

`tome_guard/` 包裝 `tools/guarded.sh`，只開 lint、verify、playtest 的固定入口，不收 shell 程式碼；不提供直接 lua 子命令，但 do 可操作 Lua console，非程式碼隔離。部署由 main 掛到沒有 shell 的席位，不在這裡改席位定義。

參數範例：`{"operation":"lint","args":["tome-magecraft"]}`、`{"operation":"playtest","args":["start","tome-magecraft","--cheat","--birth","default"]}`；後續 `probe state` 與 `stop` 仍用同一工具。

工具部署時必須設定 `/tmp/` 下各席位獨立 `TOME_GUARD_ROOT`，未設直接失敗，不猜測不存在的席位環境變數。不接收呼叫參數指定其他席位的 state。使用者有 shell 或能寫工具原始碼時，這不是安全隔離；資源邊界是 systemd cgroup，網路停用則是引擎 scratch 設定與 log 偵測，不是 network namespace。

完整時間預設、退出碼與清理方式見 `tools/README.md`。`tools_def check` 用 help 範例，不啟動遊戲。

## 任意執行能力與公司 WSL

do 的 key/type 可以開啟 Lua console；引擎載入 io 函式庫且沒有移除 io.popen，故即使沒有直接 lua 子命令，仍具任意程式執行能力（arbitrary_exec=true）。依據：vendor/t-engine4-src-1.7.6/src/main.c:1228、src/luajit2/src/lib_init.c:23、src/luajit2/src/lib_io.c:406/416、game/loader/pre-init.lua:216，以及 tools/lib/playtest/screen.sh cmd_do。這是讀碼結論，未實測 console 的 popen。

清掉 DISPLAY 只保證正常工具流程走私有 Xvfb，不是 OS 桌面隔離；任意程式可另指定 :0。公司 WSL 硬規矩仍禁止呼叫者連接真桌面、Wayland 或音訊，不能把工具當成安全沙箱。是否限制 type、--cheat 或鍵盤白名單仍待使用者選擇，目前不改互動行為。cost.time_ms=300000 是估計而非上限，等鎖與長 session 可更久；實際期限仍由 supervisor 管。
