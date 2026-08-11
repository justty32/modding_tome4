# class-pack — 職業包設計

Done when: 職業包的 class/subclass 佈局、首批技能樹邊界、暫不做項目、生成代理交付範圍都明確，可交給外部 agent 產實作草稿。

## 目標

建立一個新 addon，暫名 `tome-class-pack`，把既有 `Runewright` 與 `Witch` 合併進同一個職業包，並新增狼血劍舞系職業。

建角結構採「一個 class，多個 subclass」：

- class：暫名 `Esoterica` / 中文「異術」
- subclass：`Runewright` / 中文「盧恩術士」
- subclass：`Witch` / 中文「女巫」
- subclass：`Wolfblood Dancer` / 中文「狼血劍舞者」

這個 addon 啟用時，不應同時啟用舊的 `tome-runewright` 與 `tome-witch`，否則 talent id、effect id、birth descriptor 會重複註冊。

## 不做

- 潮汐格鬥暫不實作。
- 潮汐設計先只保留兩個未來槽位：
  - `潮汐之靈`：寒冷、潮汐靈體、守護/寒冷屬性。
  - `疊浪拳`：拳法、連擊、疊層、終結爆發。
- 不部署到真實 home。完成後需由整合者依需求跑 `tools/deploy.sh <addon>`。

## 既有內容整合

### Runewright

來源：`self_mods/tome-runewright/`。

保留現有設計與機制：

- 資源：`runecharge`
- UI：`RunewrightRuneBoard`
- superload：攔截銘文使用
- 技能樹：
  - `spell/runecraft`
  - `spell/runic-mastery`
  - `spell/inscription-lore`
  - `spell/futhark-freyr`
  - `spell/futhark-heimdall`
  - `spell/futhark-tyr`

調整：從原本掛進 `Mage` 改為掛進 `Esoterica`。

### Witch

來源：`self_mods/tome-witch/`。

調整：從原本「全新 class + Witch subclass」改為 `Esoterica` 下的 `Witch` subclass。

保留既有技能樹：

- `spell/herbalism`

新增兩棵拓展樹：

- `spell/hexcraft` / 「咒術」
- `spell/cauldron` / 「釜藥」

## 女巫拓展

### spell/hexcraft — 咒術

定位：debuff、標記、負面狀態數量收益。

建議技能：

1. `惡眼`
   單體詛咒，降低命中與豁免。
2. `針偶`
   標記目標，女巫對其造成的毒、自然、暗影傷害提高。
3. `三重咒`
   將一個短期負面狀態擴散到附近敵人，或對多名敵人施加較弱咒術。
4. `黑月契印`
   終結技，依目標身上負面效果數量造成暗影傷害。

### spell/cauldron — 釜藥

定位：地面區域、毒/疾病催化、草藥聯動。

建議技能：

1. `沸釜`
   放置短持續地面區域；敵人受自然/毒傷，友方獲得少量治療或抗性。
2. `催化`
   引爆毒/疾病類效果，造成一次自然傷害。
3. `苦湯`
   錐形噴灑，造成自然傷害，附帶低機率混亂或致盲。
4. `賢者釜火`
   被動強化草藥與釜藥技能，並讓 `女巫魔藥` 對咒術標記目標追加效果。

## 狼血劍舞者

subclass：`Wolfblood Dancer` / 中文「狼血劍舞者」。

定位：雙手主武 + 副手匕首的高機動近戰，靠短冷卻位移、前方多段斬擊、副手墊步與爆發窗口形成節奏。

持武規則：

- 永久允許主手雙手武器 + 副手匕首。
- 不增加累贅度。
- 劍舞技能預期要求此姿態，或至少要求主手雙手武器且副手為匕首。

數值設計參考原版 ToME4 戰技樹，尤其是：

- `technique/dualweapon-attack`
- `technique/duelist`
- `technique/two-handed-assault`
- `technique/battle-tactics`

### technique/wolf-blood — 狼血

通用樹。

1. `狼血誓約`
   被動。提高力量/敏捷/體質，或以更保守方式提高物理強度與物理豁免。
2. `狼之架勢`
   被動。永久允許主手雙手武器 + 副手匕首。
3. `獵群記憶`
   被動。若半徑 5 內有友方單位，提升物理豁免與體力恢復。
4. `灰燼狼血`
   主動 buff。持續數回合；每回合損失固定生命與體力。期間近戰攻擊附帶火焰傷害，物理強度提高，速度小幅提高。技能等級提高時，損耗與收益都提高。

### technique/wolf-dance — 狼劍舞

戰鬥樹。

1. `狼襲`
   距離 2 的短突進斬。會被敵人與障礙物阻擋，不穿越。冷卻短，體力消耗略高，傷害倍率小幅提高。
2. `狼之撕咬`
   向指定方向前進 1 格，然後對前方 3 格造成兩段主手傷害。冷卻一般，體力消耗較大。
3. `迅疾狼爪`
   對相鄰單體造成兩次副手匕首傷害，並獲得 1 回合 buff。施放下一個狼劍舞技能時移除該 buff，該技能傷害提高。冷卻短，體力消耗低。
4. `狼之狂暴`
   主動 buff。持續數回合；期間狼劍舞技能冷卻降低，體力消耗降低。技能等級提高時，冷卻降低幅度與體力減免提高。

## 實作要求

- 新 addon 不修改 `vendor/`。
- 不直接覆寫舊 addon；以新目錄建立職業包。
- `version = {1, 7, 6}`，避免 addon 被靜默移除。
- `weight` 不可省略。
- addon data 私有掛載點需要在 hook 裡手動 loadDefinition。
- 新 talent 必須指定 ASCII `short_name`，避免中文名生成非 ASCII id。
- timed effect id 與 talent short_name 必須有職業包前綴，例如 `CP_`。
- `Runewright` 相關現有 id 可保留 `RW_`，但要避免跟舊 addon 同時啟用。
- birth 自檢要印 stdout，供 `tools/verify.sh` grep：
  - class 存在
  - 三個 subclass 存在並被 `Esoterica` allow
  - 主要技能樹抽樣 talent 存在
  - Runewright resource/effect/UI 存在
  - Witch 新技能樹存在
  - Wolfblood/Wolfdance 技能樹存在

## 驗收

- `tools/lint.sh tome-class-pack` 退出碼 0。
- `tools/verify.sh tome-class-pack` 退出碼 0，log 無 `Lua Error`，自檢無 `FAIL`。
- 因涉及遊戲邏輯，宣稱能玩前需再跑 `tools/playtest.sh` 實際建角與施放技能。
