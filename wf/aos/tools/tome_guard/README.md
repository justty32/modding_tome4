# tome_guard

包裝 repo 的 `tools/guarded.sh`，參數為 operation（help/lint/verify/playtest）與 args 字串陣列。不經 shell 展開。

部署時固定各席位私有 `TOME_GUARD_ROOT=/tmp/aos/modding_tome4/<seat>/guard`；未設失敗，不提供共用預設。時間由 bash supervisor 及 systemd RuntimeMaxSec 限制，aos timeout_ms=0 避免10秒預設提前殺掉長工作；取消會收掉整段 session，因此 interrupt=unsafe、parallel=false、非冪等且非決定性。

範例：`{"operation":"verify","args":["tome-magecraft"]}`。playtest start後用同一工具 probe/stop；雖不提供直接 lua 子命令，do仍可操作console，不是惡意程式沙箱。資源限制與網路限制的邊界見 tools/README.md。
