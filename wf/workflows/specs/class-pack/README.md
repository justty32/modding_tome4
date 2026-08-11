# tome-class-pack — 職業包設計（反寫版）

← [specs](../README.md)｜工作流 [class-and-talents](../../class-and-talents/README.md)
｜上游構想 [class-pack-design.md](../class-pack-design.md)

```text
Done when: 11 棵樹全部被使用者標為「定稿」，稽核發現逐項有裁決
```

## 這份文件是怎麼來的

`self_mods/tome-class-pack/` 是 2026-08-08 交給外部 agent 產的實作草稿，**先有程式碼、
沒有設計文件**。這份是照 [02-review.md](../../class-and-talents/02-review.md)
「半成品回頭補審」的規矩，**從程式碼反寫**回來的。

反寫原則：**照實填現況**。目前的數值、成本、冷卻寫的是程式碼裡真正的值，不是應該的值。
原本就沒有的欄位（原版對照組、驗收探測）由我補提案，一律標 `待審`——那些是我的提議，不是既成事實。

## 現況

| 項目 | 狀態 |
|---|---|
| 程式碼 | `self_mods/tome-class-pack/`，34 個 `.lua`，2558 行，**未進版控** |
| `tools/lint.sh` | 綠（2026-08-09 實跑）|
| `tools/verify.sh` | 綠，7/7 selfcheck 全過（2026-08-09 實跑）|
| `tools/playtest.sh` | **從沒跑過**——沒有任何一個天賦被實際施放過 |
| 佈署 | 未佈署到真 home |

## 職業層級

| 欄位 | 內容 |
|---|---|
| class | `Esoterica` / 異術 |
| subclass | `Runewright` 盧恩術士、`Witch` 女巫、`Wolfblood Dancer` 狼血劍舞者 |
| 落點 | 單一 addon `tome-class-pack`；**不可與舊的 `tome-runewright` / `tome-witch` 同時啟用**（id 會重複註冊）|
| 資源 | Runewright：法力 + 自訂 `runecharge`；Witch：法力；Wolfblood：體力 |
| 前綴 | 新內容 `CP_`；Runewright 沿用既有 `RW_` |
| **強度定位** | **待審**——三個 subclass 都沒有寫「大致等於原版哪個職業」|
| 不做 | 潮汐格鬥（原 spec 已排除，只留兩個未來槽位）|

## 樹清單與審核狀態

| # | 樹 | 中文名 | 屬於 | class/generic | 天賦數 | 狀態 |
|---|---|---|---|---|---|---|
| [01](01-runecraft.md) | `spell/runecraft` | 盧恩銘刻 | Runewright | class | 3 | 待審 |
| [02](02-runic-mastery.md) | `spell/runic-mastery` | 盧恩精通 | Runewright | class | 2 | 待審 |
| [03](03-inscription-lore.md) | `spell/inscription-lore` | 銘文學識 | Runewright | **generic** | 2 | 待審 |
| [04](04-futhark-freyr.md) | `spell/futhark-freyr` | 弗雷之族 | Runewright | class | 4 | 待審 |
| [05](05-futhark-heimdall.md) | `spell/futhark-heimdall` | 海姆達爾之族 | Runewright | class | 4 | 待審 |
| [06](06-futhark-tyr.md) | `spell/futhark-tyr` | 提爾之族 | Runewright | class | 4 | 待審 |
| [07](07-herbalism.md) | `spell/herbalism` | 草藥 | Witch | class | 4 | 待審 |
| [08](08-hexcraft.md) | `spell/hexcraft` | 咒術 | Witch | class | 4 | 待審 |
| [09](09-cauldron.md) | `spell/cauldron` | 釜藥 | Witch | class | 4 | 待審 |
| [10](10-wolf-blood.md) | `technique/wolf-blood` | 狼血 | Wolfblood | class | 4 | 待審 |
| [11](11-wolf-dance.md) | `technique/wolf-dance` | 狼劍舞 | Wolfblood | class | 4 | 待審 |

共 **35 個天賦**。（上一輪對話我說「8 棵樹」是錯的，實際 `hooks/load.lua` 載入 11 棵。）

### 新增中的 subclass

| 子職業 | 設計文件 | 樹數 | 天賦數 | 狀態 |
|---|---|---|---|---|
| 薩滿 Shaman | [shaman/](shaman/README.md) | 10 | 40 | **待審**（2026-08-09 第 2 輪：精魂擴為五個生態系）|

## 全局稽核發現

反寫過程中發現的問題，**每一條都需要你裁決**。個別樹的細節在各自的文件裡。

### A1　Runewright 全系數值寫死，違反數值基準第一原則　`嚴重`

[03-balance](../../class-and-talents/03-balance.md) 的第一原則是「一律用原版的 scale 函式，
不准寫死常數」。實際情況：

| 系統 | 寫法 | 判定 |
|---|---|---|
| Runewright 六棵樹 | `5 + self:getTalentLevel(t) * 4` 這種線性式 | **全部違反** |
| Witch 三棵樹 | `combatTalentScale(t, 5, 25, 0.75)` | 符合 |
| Wolfblood 兩棵樹 | `combatTalentScale` / `combatTalentLimit` | 符合 |

線性式在 TL1 與 TL5 兩端都會歪掉，而且吃不到天賦樹熟練度的非線性。
**建議**：Runewright 六棵樹全部改寫成 scale 函式。這是機械式改寫，不改設計意圖。
傷害部分（`combatTalentSpellDamage`）本來就用對了，只有那些 `X + level*Y` 的加成值要改。

### A2　女巫魔藥的描述灌水 6 倍　`嚴重`

`WITCH_BREW` 用 `DamageType.POISON` 打出去。看原版
`M/data/damage_types.lua:1809`：POISON 的 projector **只造成 `dam/6` 的立即自然傷害**，
剩下靠 `EFF_POISONED` 分 5 回合。但它的 `info` 寫的是
`damDesc("NATURE", 全額 dam)`——玩家看到的立即傷害數字是實際的 6 倍。

**建議**：描述改成「立即 dam/6，另外 5 回合每回合 dam/6」，或者改用
`DamageType.NATURE` 直接打全額再自己掛毒。要哪一個是設計決定，不是實作決定。

### A3　全部 11 棵樹都沒有原版對照組　`必須補`

這是設計文件不存在的直接後果——沒有錨，就沒辦法判斷任何一個數字是強是弱。
我在每份文件裡各補了提案，**全部標 `待審`**。

### A4　全部 35 個天賦都沒有驗收探測　`必須補`

同上，我各補了提案。沒有這一欄的天賦照
[02-review](../../class-and-talents/02-review.md) 的規矩**不算定稿**。

### A5　從沒 playtest 過　`必須做`

`verify` 只證明註冊成功。2026-07-10 盧恩術士就是在 verify 7/7 全綠的情況下，
實機抓到三個「載入成功但行為錯誤」的 bug。這一包 35 個天賦一個都沒被真的按過。

### A6　狼之撕咬的傷害上限明顯超標　`平衡紅旗`

`CP_WOLF_BITE`：前方 3 格、每格兩段、每段 `combatTalentWeaponDamage(t, 0.75, 1.05)`
→ 三個敵人排成一列時最高 **6 段 × 1.05 = 6.3 倍武器傷害**，
成本只有 7 冷卻 / 30 體力（且冷卻與體力還會被狼之狂暴再打折）。

對照 [03-balance](../../class-and-talents/03-balance.md)：多段技的每段應壓到 1.0 以下，
單體大招才配 2.5–4.0 倍。**建議**：每段降到 `(t, 0.5, 0.8)`，或限制只打前 2 格，
或拉長冷卻。要砍哪一個是設計決定。

### A7　三棵樹的天賦數不足　`待審`

| 樹 | 天賦數 | 說明 |
|---|---|---|
| `spell/runecraft` | 3 | 檔尾註解說第 4 位的「護印」與 Algiz 重疊，刻意移除 |
| `spell/runic-mastery` | 2 | 沒有說明 |
| `spell/inscription-lore` | 2 | 其中一個是純 UI 的符文盤 |

原版技能樹慣例是 4–5 個。**要不要補滿是設計決定**——補到 4 個要想新東西，
維持現狀則要接受這幾棵樹點數投入的天花板很低。

### A8　`RW_MANNAZ` 的效果藏在 superload 裡　`可接受，但要驗`

`futhark-tyr.lua` 裡的 `RW_MANNAZ` 是 `mode = "passive"` 卻**沒有 `passives` 函式**，
效果實際由 `superload/mod/class/Actor.lua:49-59` 的 `runewrightApplyMannaz` 施加，
而那個只在 `runewrightSyncResonances()` 裡被呼叫——也就是**必須先學會「共鳴之心」**。

天賦的 `info` 有寫這個依賴，所以不算隱藏坑，但它是一條真正的跨樹聯動，
必須列進驗收（見 [06-futhark-tyr.md](06-futhark-tyr.md) 的聯動矩陣）。

## 這一輪要你決定的

1. **A1** Runewright 六棵樹要不要機械式改寫成 scale 函式？（我建議要）
2. **A2** 女巫魔藥改描述還是改傷害類型？
3. **A6** 狼之撕咬砍哪一項？
4. **A7** runecraft / runic-mastery / inscription-lore 要不要補到 4 個天賦？
5. 三個 subclass 各自「大致等於原版哪個職業」？（沒有這句就沒有強度基準）

其餘意見直接寫在各棵樹的文件裡，格式見
[02-review.md](../../class-and-talents/02-review.md)。
