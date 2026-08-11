# class-and-talents — 新職業與新技能樹

← [WORKFLOWS](../../WORKFLOWS.md)

做一個新職業、或替既有職業加一棵技能樹。**與 [addon-dev](../addon-dev/README.md) 的差別**：
addon-dev 管「這包 addon 載得起來嗎」，本工作流管「這些天賦該長什麼樣、數值憑什麼、
誰來寫、誰來審」。做完設計後仍然要走 addon-dev 的 lint → verify → playtest 才算完。

```text
Done when: 每棵樹的設計文件被使用者標為「定稿」，實作通過 addon-dev 的驗收，
           美術資產經使用者過目，且沒有任何天賦是「我覺得應該差不多」寫出來的
```

## 為什麼要獨立成一個工作流

一棵技能樹是 4–5 個天賦，一個職業是 6–8 棵樹＝**三十幾個天賦**。這個量級有三個
addon-dev 顧不到的風險：

1. **設計沒定案就開寫**——寫完才發現整棵樹的定位不對，三十個天賦重來。
2. **數值各憑感覺**——「微幅提升」在不同天賦裡變成 3% 和 30%，整個職業強度失控。
3. **產出者不是設計者**——實作交給 DeepSeek、美術交給 `agy`，兩邊都只看得到自己那一片。

所以本工作流的核心是**先把設計凍結成可交付的規格**，再讓外部模型去填空。

## 五個階段

```mermaid
flowchart LR
    D[1 設計<br/>寫成規格文件] --> R[2 審核<br/>使用者在檔案裡寫意見]
    R -->|需改| D
    R -->|定稿| I[3 實作<br/>DeepSeek API]
    I --> A[4 美術<br/>agy CLI]
    A --> V[5 驗收<br/>addon-dev 一條龍]
    V -->|不過| I
```

| 階段 | 誰做 | 入口檔 |
|---|---|---|
| 1 設計 | 我（Claude）| [01-design.md](01-design.md) |
| 2 審核 | **使用者**，我只負責改 | [02-review.md](02-review.md) |
| 3 實作 | DeepSeek API，我落檔與複驗 | [04-deepseek.md](04-deepseek.md) |
| 4 美術 | `agy` CLI，使用者過目 | [05-assets.md](05-assets.md) |
| 5 驗收 | 我，跑 addon-dev 一條龍 | [06-acceptance.md](06-acceptance.md) |

**貫穿全部階段的是 [03-balance.md](03-balance.md)——數值基準。** 設計時照它寫、
審核時照它吵、DeepSeek 的 prompt 直接把它整份貼進去、驗收時照它抽驗。
它是這套流程唯一防止「三十個天賦各憑感覺」的東西。

## 何時用 / 何時不用

| 用 | 不用 |
|---|---|
| 新職業（含 subclass）| 調一個天賦的數值 |
| 新技能樹（4 個以上天賦）| 修一個天賦的 bug → [feature-dev](../feature-dev/README.md) |
| 大改既有樹的定位 | 改描述文字、改圖示 |
| 半成品要回頭補審核 | 已定稿只差實作 → 直接進階段 3 |

## 與其他工作流的關係

- **上游**：[specs](../specs/README.md)。「要不要做這個職業」屬於 spec 的決策；
  本工作流從「已經決定要做」開始。職業層級的世界觀／定位若還沒定，先回 spec。
- **下游**：[addon-dev](../addon-dev/README.md)。階段 5 完全沿用它的關卡與鐵律，不重複。
- **借用**：[agent-driving](../agent-driving/README.md)。外部 agent 的編排心得、
  `agy` 的坑、平行契約都在那裡，本工作流只寫「職業／天賦特有」的部分。

## 內容

| 檔案 | 內容 |
|---|---|
| [01-design.md](01-design.md) | 設計階段：文件放哪、一棵樹要寫哪些欄位、命名與 id 規則 |
| [02-review.md](02-review.md) | 審核階段：使用者怎麼寫意見、狀態標記、什麼叫定稿 |
| [03-balance.md](03-balance.md) | **數值基準**：強度詞彙表、原版錨點（附行號）、資源與冷卻預算、禁區 |
| [04-deepseek.md](04-deepseek.md) | DeepSeek API 實作：切片、prompt 契約、落檔、複驗 |
| [05-assets.md](05-assets.md) | 天賦圖示與職業立繪：`agy` 的用法與驗收 |
| [06-acceptance.md](06-acceptance.md) | 驗收清單：職業特有的 playtest 探測 |
| [templates/](templates/) | 可直接複製的空白模板 |
| `session-log.md` | 本工作流 open 項（目前在跑哪個職業、卡在哪一階段）|

## 鐵律

1. **沒有「定稿」標記的天賦不准進實作。** 審核是使用者的，不是我代簽的。
2. **每個天賦都必須寫出它對照原版哪一個天賦**，以及差在哪、為什麼。
   寫不出對照組＝這個天賦沒有基準，退回重想。見 [03-balance.md](03-balance.md)。
3. **數值一律用原版的 scale 函式**（`combatTalentScale` / `combatTalentLimit` /
   `combatTalentWeaponDamage` …），不准寫死常數。理由與參數範圍見 03。
4. **美術與手感一律送人審**，AI 不判讀畫面（[AGENTS.md](../../../AGENTS.md) 鐵律 6）。
5. **DeepSeek 產出的 Lua 我自己 lint / verify / playtest 過才算數**，不採信它的自我回報。
