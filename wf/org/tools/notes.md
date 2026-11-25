# `tools` 席位的筆記

← [角色卡](README.md)

進這個席位先讀這份。只記下一個人接手需要知道的事：機器的現況、踩過的坑、做過兩次以上值得變成工具的事。做完的工作不留在這裡，看 git log。

## 公司 WSL 的現況（2026-11-25，`main` 開席位時查的）

- 系統：Ubuntu 24.04、WSL2，8 核、15GB，跟別的專案的 agent 共用。
- 已有：`luajit`、`lua5.1`、`xvfb`、`xdotool`、`imagemagick`、`premake4`、`build-essential`，以及 SDL2、SDL2_image、SDL2_ttf、OpenAL、vorbis、png、GLU 的開發套件（使用者 2026-11-25 裝的）。`sudo` 要密碼，要裝別的回 `BLOCKED`。
- 沒有：Steam、`~/.t-engine`、`agy`；`DEEPSEEK_API_KEY` 沒設。repo 外的 `t-engine64` 已編成並試起，見下節。
- `vendor/t-engine4-src-1.7.6/` 是官方 1.7.6 原始碼，含 C 層 `src/`、`premake4.lua`、`build/`，以及 `game/engines/te4-1.7.6.teae`、`game/modules/tome-1.7.6.team`、`game/modules/tome-1.7.6-gfx.team`、`game/modules/boot-te4-1.7.6-nomusic.team`。檔名跟 Steam 版（`tome.team`、`tome-gfx.team`）不一樣，沒有 `game/dlcs/`。
- `vendor/t-engine4/` 的 engine／tome Lua／gfx 已解完，三個 state 均 complete；兩次後續實跑三步皆跳過、exit 0。大小 452M（du -sh）、424596617 bytes（du -sb）；五條知識庫行號抽驗吻合。
- `tools/lib/paths.sh` 的 `TOME_SRC` 預設值已改為 `$MODKIT_ROOT/vendor/t-engine4`，同名環境變數仍可覆寫。家機 repo 在 `~/repo/moddings/tome4` 時與原預設相同；`TOME_GAME_DIR` 預設仍是 Steam 路徑。
- 行尾：2026-11-25 加了 `.gitattributes`，工作區已是 LF。在那之前 `tools/*.sh` 在這台會死在 `bash\r`。
- `systemd-run --user --scope` 帶 `MemoryMax`、`CPUQuota`、`TasksMax` 可用（實測退出碼 0；user scope 有 cpu、memory、pids 三個控制器）。
- `tools/lint.sh tome-magecraft` 在這台跑過（50 個 Lua，退出碼 0）。verify 與 playtest 還沒跑過；引擎目前只做過獨立 Xvfb smoke-test，未接線。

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

## repo 外引擎建置（2026-11-25）

- 建構樹 `/home/guanyu/.local/share/tome4-headless/src-1.7.6/` 是從 vendor 原始碼 cp -a 出來；vendor 未寫入。成品 `/home/guanyu/.local/share/tome4-headless/t-engine64`，同層 `game` symlink 指向 `src-1.7.6/game`。沒有建立 ~/opt。
- 可重現步驟：依 places 的輕工作 scope 複製來源；再先拿共用重工作鎖、同一編譯 scope 內執行 `cd <建構樹>; premake4 --lua=jit2 gmake; make config=release -j4 CC="gcc $(pkg-config --cflags sdl2) -fcommon" CXX="g++ $(pkg-config --cflags sdl2)"`；成功後把根目錄 `t-engine` 複製到外層 `t-engine64`。不開 Steam／Discord／web 編譯選項。
- premake 產生根目錄 Makefile，不能 make -C build。也不要覆寫 CFLAGS／CXXFLAGS：GNU make 命令列覆寫會吞掉生成檔原有 includes／defines；用 CC／CXX 附加 SDL2 搜尋路徑保留原旗標。`-fcommon` 用於舊 C 原始碼的 GCC 相容性；未改任何原始碼。
- 沒有缺開發套件、沒有 sudo。ELF 64-bit x86-64、ldd 無 not found；成功編譯 scope 的 memory.peak 為 387035136 bytes。證據 `/tmp/aos/modding_tome4/tools/build-engine-flags.log`，可照抄腳本 `build-engine.sh`（不是 repo 新入口）。先前錯誤與各次峰值保留在 `build-engine.log`、`build-engine-retry.log`。
- main 已在角色卡列直接 xvfb-run 的例外。獨立試起已拿共用鎖、用 3G／200%／256 scope、私有 Xvfb、清空 Wayland／DISPLAY／Pulse server、dummy/null audio 與 software GL 跑過；命令與 trap 見 `/tmp/aos/modding_tome4/tools/engine-smoke.sh`，證據 `engine-smoke.log`。log 確認 LuaJIT 2.0.2、載入 te4 1.7.6／tome 1.7.6，且 `[MODULE LOADER] done loading module Tales of Maj'Eyal Main Menu`。峰值 331788288 bytes；90 秒 timeout 後未自行結束，10 秒寬限後強殺，smoke_exit／launcher_exit 均 137，非乾淨退出或 verify PASS。已確認沒有殘留引擎／Xvfb 行程。
- 試起警告：NO SELFEXE／No bootstrap code found 後有 CWD fallback 並成功載入；nomusic boot 缺 The saga begins.ogg，另有 libpng iCCP 與 RTKit 警告。`--no-web` 不會關掉線上 profile：log 顯示自動連 profiles.te4.org 並 get news；沒有主動上傳專案檔案，但後續應在 scratch 設定關閉 connectivity（參考 tools/lib/scratch.sh），不要把 --no-web 當離線保證。
- 第一個前景 flock 等待被 shell 的 300 秒 timeout 結束，log 空、引擎未啟動；之後用背景 supervisor 與有限 flock 等待取得鎖，才產生上述試起證據。建置腳本含一次性 ln -s，原樣重跑會因 symlink 已存在失敗；重建應只重跑 premake／make／cp 步驟。
- 接線提案（尚未做）：先用環境覆寫 `TOME_GAME_DIR=/home/guanyu/.local/share/tome4-headless tools/verify.sh <addon>`，無須把機器路徑寫死 paths.sh；後續再決定是否在路徑層新增此機器 fallback。
- fetch-vendor 明確指定缺包訊息已修為「明確指定的步驟缺來源」，行為不變；bash -n 與假來源 missing 測試通過，證據 `missing-message-tests.log`。

## 此機器首次 verify（2026-11-25）

- 不改 paths.sh，環境覆寫 `TOME_GAME_DIR=/home/guanyu/.local/share/tome4-headless`：lint tome-magecraft 通過（50 Lua，exit 0）；verify tome-magecraft 的 hook complete、11 項 selfcheck 全過，verify_exit／launcher_exit 均 0。未安裝 DLC，這次載入驗收沒有因此失敗；不代表完整遊玩或 DLC 相容性通過。
- verify 整體 scope 的 memory.peak = 230739968 bytes，memory.events 的 oom／oom_kill／max 均 0。完整輸出 `/tmp/aos/modding_tome4/tools/verify-step4.log`；lint `verify-step4-lint.log`；完整遊戲 log `/tmp/aos/modding_tome4/tools/verify-step4-tmp/tome4-verify.QaNvaE/.t-engine/run.log`。`--keep` 保留 scratch，清理後沒有此輪引擎／Xvfb 殘留。
- scratch 的 disable_all_connectivity.cfg 確認為 true；log 沒有 profiles.te4.org 或 connecting／connected 記號，但仍有 `[ONLINE PROFILE] get news` 與本地 profile mount 訊息。這只是 log 檢查，不是封包監測或網路隔離證明；PlayerProfile.lua:675-680 在送出 order 前就印 get news，不能單憑這行斷言已連外。檢查證據 `verify-step4-connectivity.log`。
- 照抄執行：先把下列環境與命令放進 /tmp 腳本（本次為 `verify-step4.sh`），再 `flock -w 540 /tmp/aos/arena_cheater/locks/node.lock systemd-run --user --scope --collect -p MemoryMax=3G -p CPUQuota=200% -p TasksMax=256 -- bash /tmp/aos/modding_tome4/tools/verify-step4.sh`。腳本先 `cd /mnt/c/code/mine/modding_tome4`，`unset DISPLAY PULSE_SERVER`，export `WAYLAND_DISPLAY= SDL_AUDIODRIVER=dummy ALSOFT_DRIVERS=null LIBGL_ALWAYS_SOFTWARE=1`，export `TMPDIR=/tmp/aos/modding_tome4/tools/verify-step4-tmp TOME_PLAYTEST_STATE=/tmp/aos/modding_tome4/tools/verify-step4-state TOME_GAME_DIR=/home/guanyu/.local/share/tome4-headless`，mkdir 兩個 tmp/state 目錄，再 `bash tools/verify.sh tome-magecraft --keep`。trap EXIT 在 scope 內從 `/sys/fs/cgroup$(cut -d: -f3 /proc/self/cgroup)/memory.peak` 與 memory.events 讀峰值／OOM，保留 verify 原退出碼。長時間等鎖用 nohup supervisor 存完整 log，不讓 shell 工具的 300 秒 timeout 截斷。
- lint 照抄：`systemd-run --user --scope --collect -p MemoryMax=2G -p CPUQuota=100% -p TasksMax=64 -- env TOME_GAME_DIR=/home/guanyu/.local/share/tome4-headless bash tools/lint.sh tome-magecraft`。本輪未修改 tools/ 腳本。
