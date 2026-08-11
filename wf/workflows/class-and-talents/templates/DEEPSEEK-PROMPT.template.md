# DeepSeek 注入 prompt 模板

← [04-deepseek.md](../04-deepseek.md)

一棵樹一次請求。把下面整段（含三塊附件）送進 `chat/completions` 的 user message。
模型固定 `deepseek-v4-pro`。

---

你是 Tales of Maj'Eyal (ToME 4, 1.7.6) 的 addon 開發者，用 Lua 5.1 / LuaJIT 寫天賦定義。

## 任務

照下面〈附件 A〉的設計規格，產出**一個完整的 `.lua` 檔**，內容是一棵技能樹的
`newTalentType` 加上它底下的所有 `newTalent`。

## 硬性要求

1. **只回傳 Lua 原始碼。** 不要解釋、不要前言、不要結語。
2. 每個 `newTalent` 都必須顯式寫 **ASCII 的 `short_name`**，前綴 `<PREFIX>_`。
   絕對不要讓引擎從中文名生 id。
3. **不准使用〈附件 B〉數值基準與〈附件 C〉範本檔裡沒有出現過的 API。**
   真的需要別的東西，就在該處留一行 `-- TODO(api): <你想要什麼>`，不要自己發明函式名。
4. **所有數值都要用 scale 函式**（`combatTalentScale` / `combatTalentLimit` /
   `combatTalentWeaponDamage` / `combatTalentMindDamage` …），**不准寫死常數**。
   參數從〈附件 B〉的表挑，不要自創。
5. 每個天賦把數值包成具名函式（`getDamage` / `getDuration` / `getPower`），
   **`info` 與 `action` 必須呼叫同一個**，讓描述永遠等於實際效果。
6. `info` 用**繁體中文**，語氣照〈附件 C〉範本檔。天賦名與樹名也直接寫繁體中文。
7. 照〈附件 C〉範本檔的檔案結構、註解密度、`require` 前置寫法照抄。
8. 召喚類天賦必須沿用範本裡的 `checkMaxSummon` / `setupSummon` 寫法，不要繞過。

## 附件 A：這棵樹的設計規格（已定稿）

〈把定稿的 `NN-<樹名>.md` 全文貼進來，連「驗收探測」欄位一起〉

## 附件 B：數值基準

〈把 `03-balance.md` 全文貼進來〉

## 附件 C：同類天賦的真實範本檔

下面是本 repo 裡一個**已經通過驗證、可運作**的同類天賦檔。
照它的結構寫，不要另創風格。

〈貼一個完整的 `.lua` 檔——召喚找召喚、姿態找姿態、近戰找近戰〉

---

## 收到回應之後（我做的，不是它做的）

1. 剝掉 markdown 圍欄，我自己決定檔名與路徑後 `Write`；
2. `tools/lint.sh` → `tools/verify.sh`；
3. 照〈附件 A〉的「驗收探測」逐條跑 `tools/playtest.sh`；
4. **它用到的每個非範本 API，回 `vendor/` grep 查一次**——幻覺最常藏這裡；
5. 完整請求與回應存進 `../transcripts/<時間戳>.json`。
