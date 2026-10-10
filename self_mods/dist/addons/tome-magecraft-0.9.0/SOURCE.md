# Magecraft 0.9.0

- 來源：`self_mods/tome-magecraft/`，2026-10-10 工作區；尚未 commit／push。
- 相容模組：ToME 1.7.6；addon_version：0.9.0。
- 建置：`tools/build.sh tome-magecraft`，再複製 `.teaa` 至本目錄。
- 套件 SHA-256：`1ba52579e2cbf20653c87785c1e0d8a5d29ae2f31967ac22b1ca14b5eb99940f`。
- `SHA256SUMS` 記錄封存內每個檔案的 hash，可逐檔比對未提交來源。
- 套件含 43 個 Lua，未含 probes/tests；已逐檔比對來源。

## 驗證

純 Lua 613 項與 lint 43 檔通過。verify 輸出：

> 「magecraft」hook complete，10 項 selfcheck 全過。

真引擎：開通 2、刻印 UI 33、休息 14、基本施法 22、entity ZIP 11、投射邊界 14、
新術式 28、研究 30、真死亡記帳 14、服務介面 99、契約 107、世界 43、內容 31、完整 Game 存讀 11，最終各套皆 PASS。
測試細節與重跑入口見來源目錄 README；最終測試輸出摘要見 `VALIDATION.txt`。原始紀錄本次保留在：

- `/tmp/tome-magecraft-final/run.log`（UI 最初出生地敵人造成安全拒絕；隔離測試場地後重跑 33/33）。
- `/tmp/tome-magecraft-world/run.log`（世界＋內容）。
- `/tmp/magecraft-contract-final.txt`、`/tmp/magecraft-game-final.txt`（契約＋完整存讀）。
- `/tmp/tome4-verify.ebQb8P/.t-engine/run.log`（載入驗收）。

完整 Game 存讀是在同一引擎程序內重載；未驗 OS 程序關閉後重啟。未開真桌面，
畫面、渲染、手感、平衡留使用者判斷。本檔記成品來源，不管理本機已裝 addon 清單。
