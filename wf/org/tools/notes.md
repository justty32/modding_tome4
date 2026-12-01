# `tools` 席位的筆記

← [角色卡](README.md)

## 機器與證據保存

- 公司 WSL：Ubuntu 24.04、8核、15GB；有 LuaJIT/lua5.1、Xvfb、xdotool、ImageMagick 6 convert/import、premake4、build-essential 與 SDL2/OpenAL 等開發套件。沒有 Steam。sudo 要密碼，不能自行裝套件。
- 2026-11-26 重開機清掉整個 /tmp/aos。之前解壓、編譯、smoke、verify、review-v1/v2/v3 的 log／fixture／report 全消失；舊數字只作歷史紀錄，不能當目前可讀的證據。不要再引用舊暫存檔作入口。
- daemon 的 agent limits 曾顯示 limits_ignored，不能依賴整隻agent的cgroup後盾；吃資源命令每次自己包scope。WSLg的 DISPLAY=:0、Wayland/Pulse通真桌面，腳本一律自行隔離。

## 重產受限入口情況表

```bash
bash tools/tests/guard/run.sh /tmp/aos/modding_tome4/tools/review-v6 tome-magecraft
```

- 輸出目錄須尚不存在；重跑換新名字，不刪別人的結果。入口包輕工作scope；真遊戲經 guarded.sh 自行拿共用鎖並開3G/200%/256 scope，fixture只用輕scope或假systemd，不取得全機鎖；stale fixture 的 supervisor 仍會開啟共享 node.lock 檔。
- `tools/tests/guard/suite.py` 保存完整driver，fixture由它在輸出目錄產生。每列印PASS/FAIL與實際/預期碼；results.jsonl/summary.json保存結果，manifest.json記程式與driver的SHA256、mtime_ns，各列另存log。退出0表示全表通過。
- 表含scope拒絕42、一般1、逾時124、hidden log76、TERM143、INT130、清理拒絕70、失聯69/恢復、死client未執行、broker76、真lint/verify/verify隱藏log76、真playtest start/probe、鎖忙75、等鎖取消143、無stop124及scope inactive。
- 2026-12-01 此入口36列全PASS，manifest 全部 SHA 與最終版相同。另用真正aos工具重跑lint0、verify0（11checks，worker峰164827136）、playtest start/probe/stop全0（峰500527104、OOM0）；probe trollmire depth1 hp132/132。暫存證據會隨重開消失，以這裡的重產方式為準，不把暫存路徑當永久產出。
- aos重產：main以 `self_tools add` 掛 `wf/aos/tools/tome_guard`，envs明確給每席不同 `TOME_GUARD_ROOT`；先call lint `["tome-magecraft"]`、verify同參數，再playtest `["start","tome-magecraft","--cheat","--birth","default"]`→`["probe","state"]`→`["stop"]`。shell driver不能冒稱這是aos實跑。

## 受限入口約定與限制

- guarded.sh是入口，guard-supervisor.sh在scope外持共用鎖監督，guard-worker.sh在scope內執行。每席明確私有TOME_GUARD_ROOT，缺值64，沒有AOS_AGENT_NAME共用fallback，不chmod既有根目錄。
- aos timeout_ms=0、arbitrary_exec=true、cost.time_ms=300000（估計非上限），非冪等、非決定、不平行、interrupt unsafe。實際工作期限由bash deadline及scope RuntimeMaxSec控制。等鎖600；lint120/上限300、verify300/上限600、playtest1800/上限3600仍是時間提案。
- supervisor PID/starttime原子發佈；死活失聯69、scope仍活時start73；兩者都死則保留舊job補69並允許新start。result發佈與scope自然消失競態已修，不能把not-loaded錯蓋成清理失敗70。
- supervisor被SIGKILL後鎖fd9仍由scope子行程繼承：這是第一輪獨立檢查實測，不是本driver的SIGKILL測試。正常deadline後TERM→KILL，scope另有RuntimeMaxSec後備；若systemctl無法殺死仍active的scope，故意無限等待並持鎖，避免重工作重疊。
- client HUP/INT/TERM取消整段session。SIGKILL client留下pending由broker檢查PID並拒絕執行；只kill-0，極端PID重用仍是限制。未窮舉每個CPU指令邊界訊號、未硬灌OOM或製造不可殺死OS行程。
- 不是安全沙箱：do可經console執行Lua與 io.popen 任意程式。main.c:1228 載標準庫、LuaJIT lib_init.c:23 與 lib_io.c:406/416、pre-init.lua:216–219 未清 io.popen（均在 vendor/t-engine4-src-1.7.6）；只讀碼未實測 popen。環境清空不是桌面 socket 隔離，仍須遵守不連 :0／Wayland／音訊規矩；互動限制已回 NEEDS-USER，未擅改。disable_all_connectivity與run.log域名字串檢查不是OS網路namespace或封包監測。verify注入等selfcheck才開始，以免引擎啟動truncate覆寫假log；broker76用真worker/假playtest下層驗證，真遊戲成功另測。
- ImageMagick優先magick，無則convert；IM6真resize與假magick優先測曾通過，但原log已消失；沒有本機真IM7驗證。

## 來源解壓與引擎重建

- vendor/t-engine4-src-1.7.6 是官方來源；版本化tome-1.7.6.team/tome-1.7.6-gfx.team不同於Steam檔名。fetch-vendor支援兩種，來源仍經--steam-dir/TOME_GAME_DIR明確選，不新增自動候選。
- engine/tome/gfx必要；預設缺DLC警告，明確--only缺包失敗；state解壓前pending、成功complete，中斷可重試。舊目錄無state仍沿原marker跳過，不補判部分內容。TOME_SRC預設repo-relative，可覆寫。
- /mnt/c大量小檔I/O慢，不用300秒前景工具timeout判斷解壓失敗；長工作用scope背景記錄。絕不在bash正在跑時改同支腳本，讀偏移會失效。舊CRC/Steam/缺包fixture未收進repo，原log已消失，不宣稱目前有可重跑入口。
- repo外建構樹 `~/.local/share/tome4-headless/src-1.7.6/`，成品 `~/.local/share/tome4-headless/t-engine64`，game symlink指建構樹game；vendor不手改。歷史編譯峰387035136、smoke峰331788288，原log已隨重開消失。
- 重建：先按角色卡用輕scope複製vendor來源至repo外，再拿重工作鎖並包4G/400%/256 scope，於建構樹執行 `premake4 --lua=jit2 gmake`、`make config=release -j4 CC="gcc $(pkg-config --cflags sdl2) -fcommon" CXX="g++ $(pkg-config --cflags sdl2)"`，成功後cp根目錄t-engine至外層t-engine64。Makefile在根目錄，不make -C build；別覆寫CFLAGS/CXXFLAGS。game symlink已在，不重建。
- 初次smoke 90秒後TERM仍不退出，10秒後KILL=137，只到主選單，不是verify成功。--no-web仍會連profiles.te4.org；scratch必須寫disable_all_connectivity=true。重產smoke只照角色卡的直接xvfb-run例外指令，不恢復已消失的暫存腳本。
- 首次手動verify峰230739968、11checks通過，原log已消失；目前重驗優先用上述repo情況表入口。沒有DLC不代表完整遊玩/DLC相容性已過。

## N1–N7 收尾

- 最終版重產結果：`/tmp/aos/modding_tome4/tools/review-v6/summary.json`、`manifest.json`，driver log 在同層 `review-v6-driver.log`；真 aos 的工作 root 是 `review-v6-aos`。這些是可消失暫存證據，不是永久交付。
- 新增14列覆蓋首位 help／非首位 help64、時間錯誤訊息、dotdot/symlink root64、supervisor延遲2秒發布不誤報69、發布前HUP等待安全取消、HUP129、cleanup/broker rg錯誤74、do type --help照送給下層而非提前help（不代表下層會把它當文字輸入）。
- root先 realpath -m 再檢查 /tmp 範圍；這不是防惡意同步替換 symlink 的檔案系統沙箱。rg 讀取錯誤令原成功變74，若原工作已有失敗則保留原失敗碼並記錯誤。
- client SIGKILL 無法 trap：既有 supervisor 仍可能排鎖／執行，依原期限收尾；未加 client存活強制政策，避免 start返回後把正常 session取消。HUP 已 trap。
- tools_def check、bash -n、Python AST、git diff --check 通過；完成時無 tome4-guard scope。manifest 包含 _tooldef/_entry/deps/screen；尚未測真IM7、OOM、不可殺死scope、每個指令邊界訊號。

## 第七輪後四項低級修正

- check_job 在發布窗口補第二次 job_alive；cancel 的 supervisor log/echo 忽略輸出錯誤，避免 HUP 後回報碼被覆蓋。
- do --help 的測試僅證明照送下層；xdotool 仍可能把它當選項，log -h 同理。此次不改 screen.sh／console.sh，也不改 N1 互動能力。
- run.sh 不帶參數改 mktemp 新目錄；明確目錄仍需尚不存在。第三參數 --fixtures-only 可只跑 fixture；README 覆蓋清單和 node.lock 說明同步。
- `bash tools/tests/guard/run.sh /tmp/aos/modding_tome4/tools/review-v7 tome-magecraft --fixtures-only`：28/28 PASS，manifest SHA 全符。新加 /dev/full 輸出失敗的 HUP129，非真終端 EIO 實測；慢發布/HUP/轉送等相關舊列全部重跑。bash -n、Python AST、git diff --check 通過；此次未跑真遊戲／真 aos（main 說不必），沒有微秒窗口定序注入測試。證據仍是會消失的 /tmp，重產方式在 repo。
