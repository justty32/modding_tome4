# tome_guard

包裝 repo 的 `tools/guarded.sh`，參數為 operation（help/lint/verify/playtest）與 args 字串陣列。不經 shell 展開。

部署時固定各席位私有 `TOME_GUARD_ROOT=/tmp/aos/modding_tome4/<seat>/guard`；未設失敗，不提供共用預設。時間由 bash supervisor 及 systemd RuntimeMaxSec 限制，aos timeout_ms=0 避免10秒預設提前殺掉長工作；取消會收掉整段 session，因此 interrupt=unsafe、parallel=false、非冪等且非決定性。

範例：`{"operation":"verify","args":["tome-magecraft"]}`。playtest start後用同一工具 probe/stop；雖不提供直接 lua 子命令，do仍可操作console，不是惡意程式沙箱。資源限制與網路限制的邊界見 tools/README.md。

## 任意執行能力與公司 WSL

do 的 key/type 可以開啟 Lua console；引擎載入 io 函式庫且沒有移除 io.popen，故即使沒有直接 lua 子命令，仍具任意程式執行能力（arbitrary_exec=true）。依據：vendor/t-engine4-src-1.7.6/src/main.c:1228、src/luajit2/src/lib_init.c:23、src/luajit2/src/lib_io.c:406/416、game/loader/pre-init.lua:216，以及 tools/lib/playtest/screen.sh cmd_do。這是讀碼結論，未實測 console 的 popen。

清掉 DISPLAY 只保證正常工具流程走私有 Xvfb，不是 OS 桌面隔離；任意程式可另指定 :0。公司 WSL 硬規矩仍禁止呼叫者連接真桌面、Wayland 或音訊，不能把工具當成安全沙箱。是否限制 type、--cheat 或鍵盤白名單仍待使用者選擇，目前不改互動行為。cost.time_ms=300000 是估計而非上限，等鎖與長 session 可更久；實際期限仍由 supervisor 管。
