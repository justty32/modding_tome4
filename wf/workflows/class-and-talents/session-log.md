# class-and-talents — open 進度

只放還沒完成的活狀態。完成的移除。

## 2026-08-09 工作流建立，兩個項目排隊等審核

> 2026-08-11 使用者決定：所有職業的技能手感與數值平衡先不處理。下列設計／平衡裁決
> 暫不構成卡關；若繼續開發，只做註冊、施放、狀態生命週期、存讀檔等機械正確性，
> 以及新增／變更美術資源的人眼驗收。

工作流本身（README + 01–06 + templates）已寫好，**尚未跑過任何一次完整循環**。
下面兩項都停在階段 1／2，等使用者審核後才進實作。

### 待辦 1：`tome-class-pack` 現有 **11 棵樹**——反寫完成，平衡審核暫停

現況：`self_mods/tome-class-pack/`（未進版控），2558 行，`lint` 綠、
`verify` 7/7 全綠（2026-08-09 實跑），但**從沒 playtest 過**。

- 反寫產物：[specs/class-pack/](../specs/class-pack/README.md)——README + 11 份樹文件，
  共 35 個天賦。2026-08-09 完成。
- 來源設計：[specs/class-pack-design.md](../specs/class-pack-design.md)（只有構想，沒有數值）
- **8 條全局稽核發現**在該 README，其中 5 條需要使用者裁決（A1 數值寫死、
  A2 女巫魔藥描述灌水 6 倍、A6 狼之撕咬 6.3 倍武器傷害、A7 三棵樹天賦數不足、
  三個 subclass 缺強度定位）。
- 若繼續：先補機械 playtest/probe；A1/A2/A6/A7 與強度定位暫不處理。

### 待辦 2：薩滿（Shaman）——新 subclass，**10 棵樹 40 天賦**，設計／平衡審核暫停

使用者 2026-08-09 拍板：**併進 `tome-class-pack`**、資源用**自然平衡 equilibrium**。

- 設計產物：[specs/class-pack/shaman/](../specs/class-pack/shaman/README.md)——README + 10 份樹文件。
  2026-08-09 完成第 2 輪：精魂由陸海空三系擴為**天空／海洋／森林／荒野／沙漠五個生態系**，
  使用者給的 13 種動物全部用上。
- **三套共用機制**（都已在 `vendor/` 複驗，行號在 shaman/README §引擎依據）：
  ① **五個**附體姿態互斥（`sustain_slots`）；② 精魂計數 `is_spirit` 驅動高等精魂全樹；
  ③ 圖騰＝`never_move` 的召喚物，`wild_gift_summon_ignore_cap` 不佔召喚上限。
- **關鍵引擎事實**：類別點 1→50 級**只有 3 點**（`M/mod/class/Actor.lua:3958-3960`）。
  據此把 10 棵樹配成「起手 5 棵 + 鎖 5 棵」，玩家用 3 點類別點從鎖住的 5 棵挑 3 棵。
- **7 題待使用者裁決**在 shaman/README §待決。
- 另有**五條跨樹強度問題**列在 shaman/README §跨樹的強度問題，各自連到對應樹的待議。
- 40 個天賦的暫用圖示**全部實查過原版 1347 個檔案確認存在**（第一版一律借原版，不自製）。
- **骨架已完成並驗過**（2026-08-09，使用者選擇不等審核先發包實作）：
  `superload/mod/class/Actor.lua` 六個 `shaman*` method、`data/birth/classes/shaman.lua`
  （Shaman subclass + 掛進 Esoterica）、`data/shaman_timed_effects.lua`（**刻意留空**，
  等 DeepSeek 宣告需要哪些 EFF 再補）、`hooks/load.lua` 的**容忍缺檔載入**
  （只載已存在的樹，並剪掉 birth descriptor 裡指到未註冊樹的項目）。
  `lint` 綠、`verify` **9/9**（含新增的 `shaman_api`、`shaman_birth`）。
- **10 棵樹的注入 prompt 已產出**（`tools/deepseek-prompt.sh`，每份約 800 行 / 38 KB）。
- 下一步：DeepSeek 逐棵產 Lua → 我落檔到 `data/talents/gifts/<樹名>.lua` →
  讀它宣告的 `EFF_CP_SH_*` 清單補進 `shaman_timed_effects.lua` → lint / verify / playtest。
  建議順序：起手的 5 棵（01 天空／03 森林／06 高等精魂／07 戰爭圖騰／10 戰歌，共 20 天賦）。

## 待建

- `tools/deepseek-prompt.sh` **已建**（2026-08-09），組裝注入 prompt。
  自動呼叫 API 的 `tools/deepseek.sh` 仍待建，規格見 [04-deepseek.md](04-deepseek.md)。
- 真桌面審查角色的「路 A」（scratch home 存檔複製到真 home）**待複驗**，
  見 [06-acceptance.md](06-acceptance.md)。在複驗前一律走路 B。
