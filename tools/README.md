# tools/ — 工具鏈入口

冷啟動的 agent 只要讀這一頁就能正確做完一輪開發。每支腳本都支援 `-h`，
說明直接從該檔檔頭生成，**永遠不會和實作對不上**。

## 我想做什麼 → 跑哪支

| 我想…… | 指令 | 要多久 |
|---|---|---|
| 公司 WSL／沒有 shell 的席位：受限驗證 | `tools/guarded.sh lint <addon>` / `tools/guarded.sh verify <addon>` | 秒／1–3 分 |
| 受限遊玩 session（整段持鎖、逾時自動清理） | `tools/guarded.sh playtest start <addon> --cheat --birth default` | 3–5 分 |
| 改完程式碼，先確認沒打錯字 | `tools/lint.sh <addon>` | 秒 |
| 確認 addon 真的會被引擎載入 | `tools/verify.sh <addon>` | 1–3 分 |
| 確認遊戲邏輯真的對 | `tools/playtest.sh start <addon> --cheat --birth default` | 3–5 分 |
| 取得遊戲內狀態（地圖／生物／天賦／戰鬥結果） | `tools/playtest.sh probe --list` | 每次 ~15 秒 |
| 打包成可發佈的 `.teaa` | `tools/build.sh <addon>` | 秒 |
| 裝進自己的遊戲來玩 | `tools/deploy.sh <addon>` | 秒 |
| 在**真實桌面**開遊戲（需先問使用者） | `tools/run.sh` | 30 秒 |

`<addon>` 三種寫法都吃：`runewright`、`tome-runewright`、完整路徑。

## 受限入口（公司 WSL）

先設定本席位私有目錄，例如 `export TOME_GUARD_ROOT=/tmp/aos/modding_tome4/tools/guard`。
使用 `tools/guarded.sh playtest probe state` 取得狀態，最後 `tools/guarded.sh playtest stop`。
同一個 root 一次只能一段 session；不同席位用不同 root。每次輸出 `guard_log=`，保留完整 log、scratch 與峰值；不自動刪別人的檔。

- lint 固定 2G／100%／64 scope；verify、整段 playtest 固定 3G／200%／256，先拿全機共用鎖。
- 等鎖最多 600 秒。持鎖預設 verify 300 秒、playtest 1800 秒；`TOME_GUARD_SECONDS` 可調，硬上限各為 600／3600 秒；lint 預設120、上限300。時間預設仍是提案。
- playtest start 返回後，常駐 broker 仍持鎖與 scope；probe/do/stop 都進同一 broker。沒 stop 會 TERM，10 秒後 KILL；systemd 另有到期後備上限。逾時退出碼124、等鎖75、取消129/130/143；清理失敗70、連線檢查出錯74、連線域名偵測76。
- 環境清空 DISPLAY／Wayland，OpenAL null、Pulse 指向不存在的 socket；正常工具流程僅使用內部 Xvfb display（不是桌面 socket 隔離）。scratch 寫 disable_all_connectivity，run.log 出現 profiles.te4.org 判失敗。這不是 OS 網路隔離，沒有聲稱封包層斷網。
- `TOME_GAME_DIR` 仍可覆寫；未設時先找 Steam，再找 `~/.local/share/tome4-headless`，不改 paths.sh。addon 僅收 self_mods 下的名稱；不提供直接 playtest lua 子命令，但 do 可操作 Lua console，非程式碼隔離。
- 退出碼另有64（參數/root錯誤）、69（session不存在或supervisor失聯）、73（session啟動鎖/既有session）；75也表示client序列鎖10秒逾時。systemd-run啟動失敗保留其原碼，不專用70。
- client HUP/Ctrl-C/TERM會取消整段session。supervisor失聯時client回69；既有scope仍活著就不允許新start，待systemd到期後下次start自動記69恢復，保留舊job不刪除。舊版殘留也可在確認scope inactive後重新start，不需刪scratch。
- 若scope連KILL也無法停止，為避免工作重疊會持鎖等待（可能無限期，需人工介入）；正常上限不適用此OS故障情況。
- aos 工具在 `wf/aos/tools/tome_guard`，參數例如 `{"operation":"verify","args":["tome-magecraft"]}`。部署時必須給各席位獨立 TOME_GUARD_ROOT（未設直接失敗）；工具不收任意 shell 命令／環境。

即使沒有 shell，do 仍可用 key/type 開 Lua console，經 io.popen 執行任意程式（讀碼確認、未實測），故 aos metadata 標 arbitrary_exec=true。清 DISPLAY 不是 OS 隔離，任意程式可自行指定 :0；公司 WSL 規矩仍禁止呼叫者接真桌面／Wayland／音訊。是否限制互動待使用者決定。client SIGKILL 無法 trap，已啟動的 supervisor 仍會排鎖並按期限完成；HUP 可取消。這是受限入口，不是安全沙箱。既有 verify.sh／playtest.sh 對外用法不變。

## 驗證分層：越後面越貴也越真

```
lint  →  verify（載入 + selfcheck）  →  playtest（建角 + 程式化操控 + 文字斷言）  →  使用者看畫面
靜態      無頭，1-3 分鐘               無頭，3-5 分鐘                              人眼判斷手感/渲染
```

**不要跳級**。lint 沒過就別跑 verify——啟動一次遊戲要好幾分鐘，而語法錯誤一秒就抓得到。
反過來也一樣：**lint 與 verify 全綠不代表 addon 是對的**。2026-07-10 就抓到三個
「verify 全綠但行為錯誤」的 bug，只有真的玩才看得到。

## 鐵律

- **絕不在真實桌面裸跑 `t-engine64`。** 它沒有 `--help`，任何參數都直接開遊戲視窗。
  自動化一律走 `verify.sh` / `playtest.sh`（它們自己開 Xvfb）。要用 `run.sh` 先問使用者。
- **要宣稱「能動」必須跑過 `verify.sh` 並貼出輸出。沒跑就說沒跑。**
- **AI 取得狀態一律用 `probe` / `lua`（純文字）；截圖是產給使用者看的。**
  畫面、渲染、手感、平衡由使用者判斷——那是人眼比 AI 可靠的地方，而且圖片很吃 token。

## 目錄佈局

```
tools/
  lint.sh build.sh deploy.sh verify.sh playtest.sh run.sh   ← 6 個進入口，只有這層該被直接執行
  lib/            bash 共用層：只做行程與檔案系統編排
    playtest/     playtest.sh 專屬，不進共用聚合入口
  lua/            Lua 邏輯層：判讀、檢查、壓平
  probes/         探測庫：給 playtest.sh probe 用
```

### 為什麼是 bash + Lua 混編

分工線是**能力邊界**，不是喜好：

- 本機沒有 `lfs` / `luaposix`（只有 LuaJIT 的 `ffi`）。純 Lua 5.1 沒有目錄列舉、
  沒有 mkdir、沒有 spawn/signal/process group。這些硬搬到 Lua 只會變成一堆
  `os.execute("cp -r ...")`，比 bash 更糟也更難除錯。
- 所以：**行程與檔案系統編排留在 bash；一切判讀與邏輯放 Lua。**

| 層 | 檔案 | 職責 |
|---|---|---|
| bash 共用 | `lib/log.sh` | `die`/`info`/`ok`/`warn`；`--help` 從檔頭生成 |
| | `lib/paths.sh` | 所有路徑常數，全部可用同名環境變數覆寫 |
| | `lib/deps.sh` | `require_lua` / `require_game` / `require_headless_tools` … |
| | `lib/addon.sh` | `resolve_addon_dir` / `addon_names` / `addon_field` |
| | `lib/scratch.sh` | 拋棄式 t-engine home：跳彈窗的 cfg、cheat 開關、autobirth 規格 |
| | `lib/game.sh` | Xvfb、啟動遊戲、等 log、殺 process group |
| playtest 專屬 | `lib/playtest/session.sh` | `start` / `status` / `stop`：session 生命週期 |
| | `lib/playtest/screen.sh` | `shot` / `do` / `zoom`：截圖與 X11 輸入（**產給使用者看**）|
| | `lib/playtest/console.sh` | `probe` / `lua` / `log`：送 Lua 進遊戲並撈回純文字（**給 AI 用**）|
| Lua 邏輯 | `lua/check_init.lua` | init.lua 欄位語意（引擎行號都在檔頭） |
| | `lua/verdict.lua` | 判讀 run.log 決定驗收成敗 |
| | `lua/addon_field.lua` | 用 Lua 求值取 init.lua 欄位（不是 grep） |
| | `lua/flatten_probe.lua` | 把探測壓成單行 ASCII，並擋掉非 ASCII 與語法錯誤 |
| 探測 | `probes/*.lua` | 見下 |

`lib.sh` 是聚合入口，`source` 它就會照相依順序載入 `lib/` 的**共用**部分。
`lib/playtest/` 刻意**不**進聚合入口——只有 `playtest.sh` 需要它，
沒理由讓 `lint.sh`、`build.sh` 也載進來。

## 探測庫（probes/）

```bash
tools/playtest.sh probe --list           # 列出全部
tools/playtest.sh probe state            # 我是誰、我在哪
tools/playtest.sh probe logmirror        # ★ 先裝這支，之後每條遊戲訊息都變成純文字
tools/playtest.sh probe map              # 周圍地形 ASCII 圖
tools/playtest.sh probe actors           # 本層生物（名稱/座標/血量/距離）
tools/playtest.sh probe talents          # 天賦與剩餘點數
tools/playtest.sh probe learn T_WEAPONS_MASTERY      # 加一點天賦
tools/playtest.sh probe attack "large white snake"   # 走過去打它，印前後血量
tools/playtest.sh probe director                     # 演出系統狀態＋殘留木偶＋殘留對話框偵測
tools/playtest.sh probe director_selftest            # 演出系統 21 項自我驗證（非同步，要等）
tools/playtest.sh probe director_say                 # 演出系統 7 項台詞對話框驗證（非同步）
tools/playtest.sh probe director_recovery            # 演出系統 6 項讀檔復原驗證
```

`probe` 會自動把該次執行新增的輸出撈回來，不用再跑一次 `log`。

⚠️ 三支 director 測試都是**非同步**的，而且會**故意延後 6 秒才開演**
（`playtest.sh` 收尾送的 Escape 正是演出的跳過鍵，馬上開演會被自己跳掉）。
所以要 `sleep 24` / `sleep 16` / `sleep 6` 再 `tools/playtest.sh log | grep 'DIRECTOR.TEST'`。
細節見 [scripted-scenes.md](../docs/knowledge/scripted-scenes.md) §7。

## ⚠️ 平行跑 playtest 一定要設 `TOME_PLAYTEST_STATE`

`playtest.sh` 的 state 目錄預設是**固定路徑** `/tmp/tome4-playtest`
（`tools/playtest.sh:45`）。兩個 session 同時跑的話會互相把對方的 scratch home
`rm -rf` 掉，症狀是**假綠燈**：`start` 印「已自動建角並進入遊戲」，
但實際上 addon 沒被載入、`probe` 全部報「Lua console 沒拿到焦點」，
而送進去的 Lua 打到主選單背景的 demo 上，噴出一串跟你完全無關的
`Lua Error: /mod/class/Game.lua:541`。

2026-08-01 三個並行的 agent 各自獨立踩到一次。**平行時每個 session 給自己一個路徑：**

```bash
TOME_PLAYTEST_STATE=/tmp/my-session tools/playtest.sh start <addon> --cheat --birth default
```

（同一個變數要一路帶到 `probe` / `lua` / `log` / `stop`，否則後續指令會找錯 session。）

### 寫新探測

在 `probes/` 放一個 `.lua`，第一行的 `-- 註解`會成為 `--list` 的說明。三條規矩
（訂得死是為了讓壓平器可以很笨、很可預測，完整理由見 `lua/flatten_probe.lua` 檔頭）：

1. **註解只能整行寫**，不准行尾註解——壓平器不解析字串，分不出 `--` 是註解還是內容。
2. **每行是完整敘述**，壓平就只是用空白把行接起來。
3. **`print()` 裡只能寫 ASCII**（註解可以寫中文，會被剝掉）。中文送不進 xdotool，
   那一行會靜默消失。壓平器會擋下來並告訴你是哪個字元。

需要參數就寫裸識別字 `ARG1`、`ARG2`，會被換成加好引號的 Lua 字串。

## 還原引擎真相層

`tools/fetch-vendor.sh` 依序偵測指定路徑、`TOME_GAME_DIR`、常見 Steam 安裝位置。
沒有 Steam 的機器可明確指定官方原始碼樹：

```bash
tools/fetch-vendor.sh --steam-dir vendor/t-engine4-src-1.7.6
```

支援 Steam 與帶 `1.7.6` 的模組檔名；engine、tome、gfx 是必要素材；預設流程缺 DLC
會警告並在收尾列出跳過項目，`--only` 明確指定的步驟缺檔則失敗。`--only`、`--force` 用法不變；解壓中斷後下次會重試未完成的步驟。
公司 WSL 的解壓資源規範見 [共用資源](../wf/org/places.md#共用資源) 的對應列。

## 環境覆寫

所有路徑都能用同名環境變數蓋掉（定義在 `lib/paths.sh`）：

```bash
TOME_GAME_DIR=/opt/tome tools/verify.sh tome-relics
```

`MODKIT_ROOT` 由腳本自身位置推導，所以整包 modkit 搬到哪都不用改設定。


## 受限入口回歸情況表

`bash tools/tests/guard/run.sh /tmp/aos/modding_tome4/tools/review-v7 tome-magecraft`

明確給定的輸出目錄須尚不存在；不給參數會 mktemp 新建目錄。第三參數 `--fixtures-only` 可跳過真遊戲列。此入口包輕工作 scope，依序跑完整情況表並印每列 PASS／FAIL、實際與預期退出碼；非全過則退出1。fixture只在輸出目錄產生、不取得共用重工作鎖，但 stale fixture 的 supervisor 仍開啟 node.lock 檔；真遊戲列經 guarded.sh 拿鎖並用私有 Xvfb／遊戲scope。等鎖仍至多600秒，scope失敗不降級。需要已建好的無頭引擎、addon及既有依賴。

結果為 `results.jsonl`、`summary.json`、各列log與 `manifest.json`（含driver及受測腳本SHA256/mtime）。覆蓋成功、一般失敗、scope拒絕、鎖忙、逾時、INT/TERM/HUP、HUP輸出失敗仍129、help轉送、root正規化、慢發布、rg錯誤74、啟動等鎖取消、無stop、清理拒絕、失聯恢復、hidden log及broker76。清理拒絕與broker的下層是fixture；OOM、不可殺死OS行程、任意訊號時序不在測試範圍。真正aos掛載入口仍須另以tome_guard實跑lint／verify／playtest，不以shell driver冒充。
