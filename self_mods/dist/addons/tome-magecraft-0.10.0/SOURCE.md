# Magecraft 0.10.0

- 來源：`self_mods/tome-magecraft/`，2026-10-10 收尾整理工作區；本檔與源碼一併版本化。
- 相容模組：ToME 1.7.6；addon_version：0.10.0。
- 建置：`tools/build.sh tome-magecraft`；套件含 50 Lua，不含 probes/tests。
- 套件 SHA-256：`4be382d86c383baf284a523f670acd899ce0fcca1ddf39a53c1f2489a3692eb9`。
- `SHA256SUMS` 記錄封存內逐檔 hash；來源、封存與本輪部署的產品檔案逐檔一致。
- 本檔記成品來源，不管理本機 addon 清單。v0.9.0 歷史成品保留。

新增六元素粒子、彈道／命中／詠唱／中斷／固定結界、過熱狀態、七職從者與寶具回饋、
角色及物品圖像、敵方爆炸預警與音效。彈道為表現層，傷害仍按原機制即時結算。

## 驗證與觀看

純 Lua 613 PASS；lint 50 Lua。verify 真實輸出：

> 「magecraft」hook complete，11 項 selfcheck 全過。

視聽技術驗證 198/198；契約 107；世界 43；內容 31；自然操作 journey 33，皆 PASS。
完整 Game 同程序重載與 OS 程序冷重啟各 13/13 PASS。
Xvfb 實際按鍵 1、Return 觸發施術：傷害 35，Od 消耗 18。
Journey 明示補助金錢／材料／動作能量，未推進完整全局敵方 AI，不能代表平衡驗收。

`review/` 含四段真正遊戲錄影與兩張截圖；影片沒有音軌。
展示網頁：`docs/html/magecraft-review/index.html`（本輪本機網址 http://127.0.0.1:8321/）。
展示有補魔／解鎖夾具；角色陳列是圖像展示，不是完整契約流程。
使用者已接受網頁展示視覺；聽感、操作手感與平衡仍待確認；未開真桌面遊戲，AI 未讀遊戲圖片。
測試摘要與原始證據位置見 `VALIDATION.txt`。

## 收尾拆檔

效果圖示／粒子生命週期抽至 `data/lib/effect_visuals.lua`，載入自檢抽至
`hooks/parts/selfcheck.lua`。原 48 檔中 46 檔逐字不變；另外兩檔的效果機制正文
與自檢內容也逐字保留。新套件及正式部署含 50 Lua，三方逐檔比對一致。
歷史 198 項視聽等驗證屬拆檔前；拆檔後驗證另列 `VALIDATION.txt`。

拆檔後：pure 613、lint 50、verify 11、fresh 效果 61／殘留 24／完整 Game 重載 13 全 PASS。
