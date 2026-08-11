# 4 實作階段 — 用 DeepSeek API 產 Lua

← [class-and-talents](README.md)

```text
Done when: 定稿的樹變成 repo 裡的 .lua，且通過我自己跑的 lint / verify / playtest
```

## 它跟 `pi` / `agy` 不一樣

[agent-driving](../agent-driving/README.md) 驅動的是**能自己讀寫檔案的 agent**。
DeepSeek 走的是 **HTTP API，純文字進、純文字出**——它讀不到 repo，也寫不了檔。

這改變了分工：

| | agent（`pi`）| DeepSeek API |
|---|---|---|
| 誰提供上下文 | 它自己讀 repo | **我，全部塞進 prompt** |
| 誰決定檔案路徑 | 它 | **我** |
| 誰跑 lint/verify | 它（我複驗）| **我，它跑不了** |
| 失敗的樣子 | 它卡住、亂改別的檔 | 它回一段幻覺 API 的 Lua |

**優點**是它動不了 repo，弄不壞任何東西——不需要「開工前先 commit」那道煞車。
**缺點**是它看不到真相層，所以幻覺 API 的機率高，全靠 prompt 餵與事後複驗擋。

## 環境

- 金鑰：環境變數 `DEEPSEEK_API_KEY`（已備妥）。
- 端點：`https://api.deepseek.com/chat/completions`。
- 模型（2026-08-09 由 `GET /models` 實查）：`deepseek-v4-pro`、`deepseek-v4-flash`。
  **天賦 Lua 一律用 `-pro`**；`-flash` 只拿來做描述文字潤稿這種不涉及 API 正確性的事。
- 餘額查詢：`GET https://api.deepseek.com/user/balance`。開工前看一眼，
  跑完一個職業（30+ 天賦）也看一眼，把花費記進 `session-log.md`。

## 切片原則：一次一棵樹

一棵樹＝一個 `.lua` 檔＝一次請求。**不要一次丟整個職業。**

理由：一棵樹的定稿文件 + 數值基準 + 範本檔，塞進一次請求已經不小；
再大就會開始掉細節。而且一棵樹壞了只要重跑一棵樹。

天賦之間有強聯動的（例如高級精魂要讀精魂的等級），把**被依賴的那棵樹先做完、
lint 過**，再把它的實際成品當範本一起餵給下一棵。

## Prompt 契約：三塊必附

缺任何一塊，產出品質會斷崖式下降。模板在
[templates/DEEPSEEK-PROMPT.template.md](templates/DEEPSEEK-PROMPT.template.md)。

1. **定稿的樹設計文件全文**——連「驗收探測」欄位一起附。
   它知道自己會被怎麼驗，寫出來的東西會比較守規矩。
2. **[03-balance.md](03-balance.md) 全文**——這是它唯一的數值來源。
3. **一個 repo 裡真實可運作的同類天賦檔全文**當範本。
   不是片段，是整個檔。它會照抄結構、照抄註解風格、照抄 `newTalentType` 的寫法。
   同類的定義：召喚找召喚、持續姿態找持續姿態、近戰找近戰。

輸出要求寫死三條：

- **只回傳 Lua 原始碼**，不要解釋、不要 markdown 圍欄外的任何文字；
- **不准使用範本與基準文件裡沒出現過的 API**；真的需要就在檔案裡留
  `-- TODO(api): <想要什麼>` 註解，由我去查真相層補；
- 每個天賦的 `info` 描述必須呼叫跟 `action` 同一個具名函式取數值。

## 落檔與複驗

**我落檔，不讓它決定路徑。** 收到回應 → 我決定檔名 → `Write` → 進複驗。

複驗四項，一項都不能跳：

1. `tools/lint.sh <addon>`；
2. `tools/verify.sh <addon>`，看 selfcheck 與 `Lua Error`；
3. `tools/playtest.sh` 照設計文件的「驗收探測」逐條跑（見 [06-acceptance](06-acceptance.md)）；
4. **它用到的每個非範本 API，回 `vendor/` 查一次**。這是幻覺最常藏身的地方。

## 已知會踩的坑

實作前就把這幾條寫進 prompt，比事後修便宜：

| 坑 | 防法 |
|---|---|
| 中文名生出非 ASCII 的 talent id | prompt 明寫「每個 `newTalent` 必須有 ASCII `short_name`，前綴 `<PREFIX>_`」 |
| 忘記 `require = gifts_req1` 之類的前置 | 範本檔裡有，明講「照範本填 `require`」 |
| 幻覺出不存在的 helper | 「只准用範本與基準文件出現過的 API」＋事後回查 |
| 描述文字與實際數值不一致 | 「`info` 與 `action` 必須呼叫同一個具名函式」 |
| 直接寫死數字 | 附 03 的第一原則，並在複驗時 grep 有沒有裸常數 |
| 忘記 `data/` 不會自動掃描 | 這部分**我自己寫**——`hooks/load.lua` 的 `loadDefinition` 不外包 |

**骨架不外包**：`init.lua`、`hooks/load.lua`、birth descriptor、資源定義這些
「錯了整包載不起來」的檔案由我寫。DeepSeek 只寫天賦內容檔。

## `tools/deepseek-prompt.sh`（已建，2026-08-09）

組裝一棵樹的完整注入 prompt——三塊附件自動從 repo 串進去，不必手貼。

```bash
tools/deepseek-prompt.sh <樹設計文件.md> [輸出檔]
tools/deepseek-prompt.sh wf/workflows/specs/class-pack/shaman/01-spirit-sky.md
```

附件來源寫死在腳本開頭：`03-balance.md`（數值基準）、
`self_mods/tome-class-pack/data/talents/spells/hexcraft.lua`（addon 檔案結構與註解風格，
它的數值全部走 `combatTalentScale`，是本 repo 唯一「符合基準」的完整範例）、
以及原版 `gifts/summon-melee.lua:20-305`（**同時含會動的 War Hound 與不會動的 Jelly**——
後者 `never_move = 1` 正是圖騰要照抄的形制）。

換職業／換樹型時要改的就是那三個變數。一棵樹的 prompt 約 750 行 / 36 KB。

**還沒建的是自動呼叫 API 的那一支。** 目前是把產出的檔案自己貼進 DeepSeek，
或用腳本檔頭註解裡那段 `curl + jq`。要走自動化再建 `tools/deepseek.sh`：

```text
tools/deepseek.sh -f <prompt.md> -o <out.lua> [--model deepseek-v4-pro]
  POST /chat/completions → 剝掉 markdown 圍欄 → 寫 out
  完整請求與回應存進 wf/workflows/class-and-talents/transcripts/<時間戳>.json
  沒有 DEEPSEEK_API_KEY 就直接失敗，不要靜默略過
```

逐字紀錄要留——[agent-driving](../agent-driving/README.md) 的經驗是，
外部模型的失敗模式只有回頭讀原始請求才看得出來。
