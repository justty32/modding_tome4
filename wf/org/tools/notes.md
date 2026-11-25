# `tools` 席位的筆記

← [角色卡](README.md)

進這個席位先讀這份。只記下一個人接手需要知道的事：機器的現況、踩過的坑、做過兩次以上值得變成工具的事。做完的工作不留在這裡，看 git log。

## 公司 WSL 的現況（2026-11-25，`main` 開席位時查的）

- 系統：Ubuntu 24.04、WSL2，8 核、15GB，跟別的專案的 agent 共用。
- 已有：`luajit`、`lua5.1`、`xvfb`、`xdotool`、`imagemagick`、`premake4`、`build-essential`，以及 SDL2、SDL2_image、SDL2_ttf、OpenAL、vorbis、png、GLU 的開發套件（使用者 2026-11-25 裝的）。`sudo` 要密碼，要裝別的回 `BLOCKED`。
- 沒有：Steam、`t-engine64`、`~/.t-engine`、`agy`；`DEEPSEEK_API_KEY` 沒設。
- `vendor/` 只有 `t-engine4-src-1.7.6/`：官方 1.7.6 原始碼，含 C 層 `src/`、`premake4.lua`、`build/`，以及 `game/engines/te4-1.7.6.teae`、`game/modules/tome-1.7.6.team`、`game/modules/tome-1.7.6-gfx.team`、`game/modules/boot-te4-1.7.6-nomusic.team`。檔名跟 Steam 版（`tome.team`、`tome-gfx.team`）不一樣，沒有 `game/dlcs/`。
- `vendor/t-engine4/` 的 engine／tome Lua／gfx 已解完，三個 state 均 complete；兩次後續實跑三步皆跳過、exit 0。大小 452M（du -sh）、424596617 bytes（du -sb）；五條知識庫行號抽驗吻合。
- `tools/lib/paths.sh` 的 `TOME_SRC` 預設值已改為 `$MODKIT_ROOT/vendor/t-engine4`，同名環境變數仍可覆寫。家機 repo 在 `~/repo/moddings/tome4` 時與原預設相同；`TOME_GAME_DIR` 預設仍是 Steam 路徑。
- 行尾：2026-11-25 加了 `.gitattributes`，工作區已是 LF。在那之前 `tools/*.sh` 在這台會死在 `bash\r`。
- `systemd-run --user --scope` 帶 `MemoryMax`、`CPUQuota`、`TasksMax` 可用（實測退出碼 0；user scope 有 cpu、memory、pids 三個控制器）。
- `tools/lint.sh tome-magecraft` 在這台跑過（50 個 Lua，退出碼 0）。verify 與 playtest 還沒跑過，因為沒有引擎。

## 來源解壓接手事項（2026-11-25）

- `tools/fetch-vendor.sh` 接受原始碼樹的版本化 tome／gfx 檔名，沿用 `--steam-dir`／`TOME_GAME_DIR`，不新增自動來源候選。engine／tome／gfx 必要；預設缺 DLC 時 warn 並在收尾列出；`--only` 明確指定的步驟缺包一律失敗。資源做法只看 [places 的共用資源](../places.md#共用資源)，不在這裡另抄數字。
- 目的地 `.fetch-vendor-<marker>.state` 解壓前寫 pending，unzip 與標記檢查成功才 complete；失敗或中斷下次重試。舊版無 state 的目錄仍沿用原標記跳過，無法補判舊版留下的部分內容。
- `/mnt/c` 解 gfx 很慢（大量小檔與 WSL p9 I/O），不要用 300 秒前景工具逾時判定解壓失敗。這次第一次被 shell timeout 中斷後，pending 機制成功讓下一次續做；用背景 supervisor 保留受限 scope，log 在 `/tmp/aos/modding_tome4/tools/fetch-resume.log`。
- `fetch-resume.log` 記錄 gfx 解壓完成，但因我在它執行時修改同支腳本，bash 後續讀取的偏移失效，收尾 syntax error、exit 2。不是成功整輪證據；教訓：以後不要在長跑腳本未退出時原地編輯同檔。完整成功證據為後續 `fetch-second.log`、`fetch-third.log`（兩輪都三步跳過、缺 DLC 警告與收尾清單、exit 0）；`output-size.log` 有大小與 Done when 檔案檢查 PASS。背景 supervisor 均已完成。
- 已過 `bash -n`、`git diff --check`、lint tome-magecraft（50 Lua）、TOME_SRC 預設與覆寫驗證；證據 `static-checks.log`。小型 CRC 損壞包實測解出 marker 後失敗，pending 保留、恢復包後不誤跳過、重試成功、冪等與 --force 通過：`fixture-tests.log`。
- 假 Steam 目錄六步解壓／冪等測試通過：`steam-fixture-tests.log`。缺 gfx（預設及明確指定）、缺 tome、預設無 DLC 警告收尾、明確指定 DLC 缺包失敗通過：`missing-tests.log`。測試腳本均在上述 /tmp 目錄，不是新增 repo 測試入口。
- 五條不同檔引用以 sed -n 抽驗均吻合，詳 `citation-checks.log`：engine/Module.lua:498-503、mod/class/Actor.lua:4041、engine/Quest.lua:26-29、engine/Game.lua:470-483、engine/interface/ActorLevel.lua:138。
- 真實 Steam 安裝這台無法驗證；未驗證原始碼版 Lua 與 Steam 版逐檔相同。沒有啟動遊戲或編譯。
- 注意：本 agent 掛上時的 mem_total_mb／procs_total 在這台 daemon 的 procs_state.json 是 `limits_ignored`，整隻 agent 沒有 cgroup 後盾；吃資源指令只靠每次自己包的 scope。

## 坑

- 這台開著 WSLg：行程預設繼承 `DISPLAY=:0`、`WAYLAND_DISPLAY=wayland-0`，`/mnt/wslg/PulseServer` 通到 Windows 的喇叭。這個席位掛上時這些已被清掉，但腳本不能假設呼叫的人都清過：啟動遊戲的地方自己要設好 `DISPLAY`，並確認那個 display 是 Xvfb。

## 值得變成工具或清單的事

（還沒有）
