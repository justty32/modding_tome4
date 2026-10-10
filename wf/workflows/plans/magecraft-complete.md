# Magecraft：完成視聽與實際操作驗收

2026-10-10：使用者指出 v0.9 的特效／動畫未完成，明確要求「做完整」。
此前的機制驗收保留為基線，但不代表產品完整。本輪不加入劇情。

Done when: 21 組術式、七職從者／寶具、詠唱／中斷／過熱／固定結界、敵人預警與消耗品都有
與用途相符的視聽回饋；角色與圖示不依賴字元／預設佔位；真引擎能建立、更新和清理粒子，
機制回歸保持；有連貫的實際操作證據與供使用者看的截圖；完成版本化打包和部署。
畫面／渲染／手感由使用者判斷，依 AGENTS 鐵律 6 不由 AI 讀圖代驗；這項未取得證據時，
不可把整體「做完整」目標宣稱已達成，先完成可自主完成的全部工作並保留明確待驗項。

## 驗收矩陣

| 要求 | 必要證據 |
|---|---|
| 21 種術式回饋 | 真 useTalent/完成詠唱觸發；六元素及不同效果有可區辨圖形／音效；不是只有helper可呼叫 |
| 彈道／命中／範圍 | 真渲染粒子建立與有限生命消失，目標點與實際打擊一致；不改原有即時結算規則 |
| 詠唱／中止／增益／過熱 | actor粒子存在正對照，刷新／解除／死亡／存讀後清理，狀態有真圖示 |
| 固定結界 | 地面範圍固定於施法點；玩家移出不把圈帶走，重入／到期／換圖清理 |
| 七從者＋兩使魔 | 真圖像路徑解析與引擎影像成功，不退ASCII；招式／寶具表現不同 |
| NPC／敵人／物品 | 真資產存在及引擎解析，爆炸warning持續顯示並準時終止 |
| 聲音 | 名稱對照真ogg與引擎載入無unknown file；實際聽感留使用者 |
| 操作 | 新角到學院、付費開通、刻印／施術、服務面板、物品、契約與寶具的連貫引擎操作，說明測試夾具範圍 |
| 回歸 | v0.9基本施法／研究／供魔／死亡／存讀／世界／介面對應測試保持；lint＋verify通過 |
| 交付 | 新版SOURCE／hash／驗證摘要／截圖路徑、build、正式deploy，舊v0.9成品保留 |
| 視覺與手感 | 使用者實看截圖與遊戲確認；未確認不能由技術測試代替 |

## 分工

- full_caster：visuals helper、自製粒子、caster/resolver 21配方接點。
- full_summons：從者／使魔圖像、招式／寶具／令咒視聽。
- full_ui：timed_effects／talent pool／槽圖示、詠唱／buff／過熱生命週期。
- full_content：NPC／敵人／物品圖像與敵人預警、world視覺。
- full_tests：獨立視聽測試與連貫操作probe。
- root：載入整合、來源審查、回歸與流程驗收、交付／文件，不以測試數量代替完整性。

## v0.10 現況與剩餘工作

視聽實作與技術驗證已完成，使用者已接受網頁展示視覺；實玩手感與聽感保留待驗。只使用 Xvfb，
未開真桌面、未由 AI 讀圖代驗；使用者已授權收尾整理、commit 與 push，提交結果由主線記錄；新版 build／版本化交付／正式 deploy 已完成，重構前來源／封裝／部署 48 Lua 逐檔一致。

| 證據 | 本輪結果與邊界 |
|---|---|
| 視聽探測 | 198/198 PASS；驗建立／接點／清理與資產，未代替人眼判斷 |
| 機制回歸 | contracts 107、world 43、content 31；prepare 2、UI 33、rest 14、selftest 22、save 11、edges 14、mechanics 28、progression 30、kills 14、services 99 全 PASS；root 末輪回歸日誌無 Lua Error／coroutine error，其他歷史紀錄與修正說明見 VALIDATION.txt |
| 連貫操作 | journey 33 PASS；依 probe 建立的 scratch 場景，不冒充完整自然遊玩 |
| 真鍵盤 | Xvfb 按 `1`＋`Return`，實際目標失血 35、Od 消耗 18 |
| 完整 Game 持久化 | 同程序重載 13、OS 冷重啟 13 PASS；使用者全部 addon 組合另待確認 |
| 供人審閱 | [本機頁面](http://127.0.0.1:8321/)：4 段無聲錄影＋2 張截圖；[原檔](../../../docs/html/magecraft-review/index.html) |
| 交付 | v0.10.0 build、[SOURCE](../../../self_mods/dist/addons/tome-magecraft-0.10.0/SOURCE.md)／SHA256SUMS／teaa 與明確 deploy 已完成；重構前 48 Lua 三方逐檔一致；收尾版本以 SOURCE 為準 |
| 人眼／聽感 | 使用者已接受網頁展示視覺；實玩手感與聽感仍待確認，錄影無音軌 |

v0.9 歷史機制數據與舊成品保留於 [README](../../../self_mods/tome-magecraft/README.md)
及 `self_mods/dist/addons/tome-magecraft-0.9.0/SOURCE.md`，不把它們改寫為本輪視聽全部通過。
待使用者項已記入 [WAIT_USER](../../WAIT_USER.md)。

## 使用者審閱回覆（2026-10-10）

使用者已看本機網頁並表示「覺得 OK」。這確認展示片段的視覺接受度，
未涵蓋無音軌影片的聽感或完整實玩平衡。另指出歷史問題：特效產生後，
數回合過去且角色離開，特效仍留在原地。本輪追加針對移動、離開視野、
回合推進與到期清理的實機回歸，區分有限動畫、跟隨角色的狀態與固定地面結界。

針對歷史殘留的實機回歸已完成 **24/24 PASS**：142 次 Player:move、
離開 FOV／viewport 3160ms 再返回；真施術 cast/hit/trace 原生 emitter 已死且原 map 無登記。
角色 buff 隨原生 MO 移動並到期清除、詠唱移動中斷清除；固定結界有效期留原地，
到期／真死亡／換圖後 renderer 與原 map handle 均清。未手動渲染／刪除被測粒子來促成結果。
產品未改，新增 `tools/probes/magecraft_residue.lua` 防回歸；
證據：`self_mods/dist/addons/tome-magecraft-0.10.0/evidence/residue-final.txt`。

## 今日收尾（2026-10-10）

使用者授權全部整理、commit 與 push。維持行為的拆分只有兩個接縫：
`data/lib/effect_visuals.lua` 接管 timed_effects 的視聽 wrapper，
`hooks/parts/selfcheck.lua` 接管 load hook 的自檢；不新增文件分層或遊戲機制。
現來源 50 Lua、lint PASS；原 48 檔中 46 檔逐字不變，兩入口抽離後效果機制正文與 selfcheck 內容也不變。
重構後 verify 11、fresh 效果 61／殘留 24／完整 Game 重載 13 全 PASS；已重新 build／deploy，50 Lua 三方逐檔一致。歷史 48 檔交付證據仍標為重構前。
網頁視覺已接受且殘留回歸 24/24 PASS；實玩聽感、手感及完整 addon 組合仍見 WAIT_USER。
