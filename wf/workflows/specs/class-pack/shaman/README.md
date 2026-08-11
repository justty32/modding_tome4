# 薩滿 Shaman — subclass 設計 ｜狀態：待審

← [class-pack](../README.md)｜工作流 [class-and-talents](../../../class-and-talents/README.md)
｜[數值基準](../../../class-and-talents/03-balance.md)

```text
Done when: 10 棵樹全部被使用者標為「定稿」，§待決 的 7 題有裁決
```

## 本輪變更

> **第 2 輪**：精魂從陸海空三系擴為**五個生態系**——天空、海洋、森林、荒野、沙漠。
>
> - 樹從 8 棵變 **10 棵**，天賦從 32 個變 **40 個**。
> - **你給的 13 種動物現在全部用上了**（第 1 輪只放得下 9 種，砍了蛛象貓鹿）。
> - 附體姿態從 3 種變 **5 種**，仍然共用一個互斥槽——一次只能附一種。
> - 查到一個決定性的數字（見下），據此把**一半的樹改成起手鎖住**。
> - 高等精魂的計數上限隨之上調（8 種 → 10 種、40 級 → 50 級）。

## 一句話定位

**你不是一個人在打**——薩滿把精魂附在自己身上、召在身邊、釘在地上，
用三種不同的「不是我本人」來打完一場仗。

## ⚠️ 先講一個決定性的數字

`M/mod/class/Actor.lua:3949-3962`（已複驗）：

| 點數 | 每級給多少 | 1→50 總共 |
|---|---|---|
| 職業點 `unused_talents` | +1／級，逢 5 的倍數再 +1 | 約 **59** |
| 通用點 `unused_generics` | +1／級，逢 5 的倍數 -1 | 約 **39** |
| **類別點** `unused_talents_types` | **只在 10、20、34 級各給 1** | **3** |

**類別點只有 3 點。** 這一條決定了 10 棵樹該怎麼配：

- 十棵樹全部起手解鎖 → 玩家有 40 個天賦、59 點，隨便撒，沒有任何取捨；
- 十棵樹鎖太多 → 玩家一輩子只解得開 3 棵，另外幾棵形同不存在。

所以配法是 **5 棵起手解鎖 + 5 棵鎖住**，玩家用 3 點類別點從 5 棵裡挑 3 棵。
起手那 5 棵必須自成一套能打的完整配置，鎖住那 5 棵則是**特化方向**。

這也順帶回答了「40 個天賦會不會太多」：**會，而且是刻意的**。
59 點分不完 40 個天賦（全部滿點要 200 點），所以每一局的薩滿都長得不一樣。
這是 ToME 職業的正常設計——原版 Summoner 也是 8 棵樹點不完。

## 職業層級

| 欄位 | 內容 |
|---|---|
| 落點 | 併入 `tome-class-pack`，`Esoterica`（異術）底下第四個 subclass（使用者 2026-08-09 拍板）|
| 英文名 / 中文名 | `Shaman` / 薩滿 |
| `power_source` | `{ nature = true }` |
| 資源 | **自然平衡 equilibrium**（使用者拍板）。wild-gift 系不需要資源池天賦——Summoner 的起手天賦裡沒有任何 pool（`M/data/birth/classes/wilder.lua:88-93`）|
| 屬性 | `stats = { wil = 5, cun = 3, con = 1 }` |
| **為什麼 cun 是次要屬性** | `checkMaxSummon` 的召喚上限是 `floor(getCun()/10)`（`M/data/talents/gifts/gifts.lua:105`）。薩滿吃召喚，靈巧不夠就召不出東西。這不是配味道，是硬需求 |
| `life_rating` | 10（對照 Summoner 的 `max_life = 90`）|
| 起手裝備 | 待審：建議心靈之星（吃 `combatMindpower`，與 wild-gift 系一致）+ 輕甲 |
| 前綴 | talent `T_CP_SH_*`、timed effect `EFF_CP_SH_*` |
| **強度定位** | **待審**——建議對標原版 **Summoner**（同為 wild-gift + 召喚為主），但薩滿的召喚比重較低、自身姿態與陣地比重較高 |
| 不做 | 龍、昆蟲（使用者明講）。不做地形需求——精魂是靈體，鯊與鯨在陸地上一樣召得出來 |

## 樹清單

10 棵 class 樹，40 個天賦。**起手 5 棵、鎖 5 棵**（理由見上）。

| # | 樹 id | 中文名 | 起手 | 天賦數 | 狀態 |
|---|---|---|---|---|---|
| [01](01-spirit-sky.md) | `wild-gift/spirit-sky` | 天空精魂 | **true** | 4 | 待審 |
| [02](02-spirit-sea.md) | `wild-gift/spirit-sea` | 海洋精魂 | false | 4 | 待審 |
| [03](03-spirit-forest.md) | `wild-gift/spirit-forest` | 森林精魂 | **true** | 4 | 待審 |
| [04](04-spirit-waste.md) | `wild-gift/spirit-waste` | 荒野精魂 | false | 4 | 待審 |
| [05](05-spirit-desert.md) | `wild-gift/spirit-desert` | 沙漠精魂 | false | 4 | 待審 |
| [06](06-spirit-high.md) | `wild-gift/spirit-high` | 高等精魂 | **true** | 4 | 待審 |
| [07](07-totem-war.md) | `wild-gift/totem-war` | 戰爭圖騰 | **true** | 4 | 待審 |
| [08](08-totem-peace.md) | `wild-gift/totem-peace` | 寧和圖騰 | false | 4 | 待審 |
| [09](09-totem-nature.md) | `wild-gift/totem-nature` | 自然圖騰 | false | 4 | 待審 |
| [10](10-war-song.md) | `wild-gift/war-song` | 戰歌 | **true** | 4 | 待審 |

全部 mastery 0.3。外加通用樹 `cunning/survival` {true, 0}、`technique/combat-training` {true, 0}。

**為什麼是這 5 棵起手**：天空（遠程單體）＋ 森林（近戰召喚與生存）＋ 戰爭圖騰（陣地）
＋ 戰歌（光環）＝ 一套完整能打的配置；高等精魂起手解鎖是因為它是這個職業的**識別系統**，
鎖住它等於讓玩家在 10 級之前感覺不到自己在玩薩滿。

**鎖住的 5 棵是特化方向**：海洋＝硬撐續航、荒野＝速度爆發、沙漠＝毒與消耗、
寧和圖騰＝團隊維持、自然圖騰＝地形與資源。3 點類別點挑 3 個。

## 動物名冊　**← 你給的 13 種現在全部用上了**

每棵生態樹四個位置，形狀一致：**附體 → 主動 → 召喚 → 大招**。

| 系 | 附體（位階 1）| 主動（位階 2）| 召喚（位階 3）| 大招（位階 4）|
|---|---|---|---|---|
| **天空** | 鷹・銳目 | 鴉・啄目 | **梟**・夜狩 | **隼**・俯衝 |
| **海洋** | 龜・堅甲 | 鯊・血嗅 | **獺**・逐流 | 鯨・潮歌 |
| **森林** | 熊・厚毛 | 蛛・織網 | 狼・群嗥 | 鹿・林蔭 |
| **荒野** | 貓・輕步 | 虎・撲殺 | **野牛**・奔踏 | 象・震地 |
| **沙漠** | **蜥**・鱗甲 | **蠍**・毒尾 | 蛇・沙湧 | **禿鷲**・腐食 |

粗體是我補的 7 種（梟、隼、獺、野牛、蜥、蠍、禿鷲）——都不是龍也不是昆蟲。
**蠍屬蛛形綱，與你名單裡的蛛同一類，我判定可用，但你可以否決**（見待決 2）。

五棵樹形狀一致，靠**機制風味**區隔，不靠改變結構：

| 系 | 風味 |
|---|---|
| 天空 | 精準、視野、位移——打單體、機動 |
| 海洋 | 護甲、緩速、續航——撐得住、控速度 |
| 森林 | 生命、群體、再生——召喚流、拖 |
| 荒野 | 速度、爆發、條件加成——高風險高回報 |
| 沙漠 | 毒疊層、削弱、吸取——DoT 與消耗 |

## 共用機制（三套，貫穿全部 10 棵樹）

### 機制一：附體互斥　`sustain_slots`

**五個**附體姿態——鷹魂・銳目、龜魂・堅甲、熊魂・厚毛、貓魂・輕步、蜥魂・鱗甲——
共用 `sustain_slots = "cp_sh_spirit_form"`，**同時只能附一種精魂之體**。

引擎支援已複驗：`M/mod/class/Actor.lua:6426-6433` 在啟動時看 `ab.sustain_slots`，
把同槽的舊天賦自動關掉；`:6475-6480` 在關閉時清槽。原版
`M/data/talents/celestial/chants.lua:39` 就是這樣做的。

**這條是刻意的設計決定**，解決既有職業包的一個毛病：
[04-futhark-freyr](../04-futhark-freyr.md) 的溫優與 [05](../05-futhark-heimdall.md) 的阿爾吉茲
都是「開了只有好處」的持續技，違反 [03-balance](../../../class-and-talents/03-balance.md) 禁區第 2 條。
薩滿的五個附體從第一天就有取捨，而這個取捨正好給了
[06-spirit-high](06-spirit-high.md) 的大招一個明確的意義：**短時間內解除互斥**（最多套 3 種）。

### 機制二：精魂計數　`is_spirit`

20 個精魂天賦每個都帶兩個自訂欄位：

```lua
is_spirit = true,
spirit_element = "sky" / "sea" / "forest" / "waste" / "desert",
```

[06-spirit-high](06-spirit-high.md) 全樹靠這兩個欄位運作：

| 量 | 定義 | 範圍 | 計算上限 |
|---|---|---|---|
| **種類數** | `t.is_spirit` 為真的天賦個數 | 0–20 | 計 10 |
| **總等級** | 同上，加總 `getTalentLevelRaw` | 0–100 | 計 50 |

冷卻降低走原版既有的 `talent_cd_reduction[t.id]`——已複驗
`M/mod/class/Actor.lua:6885`。用
`talentTemporaryValue(p, "talent_cd_reduction", { [tid] = n })` 施加。

### 機制三：圖騰　不會動的召喚

圖騰是**不會動、會脈動光環的召喚物**。原版有現成範本：`gifts/summon-melee.lua` 的
果凍（Jelly），`:260` 就是 `never_move = 1`，並用
`resolvers.talents{ [T_JELLY_PBAOE] = level }` 讓它每回合自己放一次範圍技。

```lua
never_move = 1, cant_be_moved = 1,
ai = "summoned", ai_real = "dumb_talented_simple", ai_state = { talent_in = 1 },
resolvers.talents{ [<該圖騰的光環天賦>] = self:getTalentLevelRaw(t) },
summoner = self, summoner_gain_exp = true,
wild_gift_summon = true, wild_gift_summon_ignore_cap = true,
summon_time = t.summonTime(self, t),
no_drops = 1, negative_status_effect_immune = 1,
```

**`wild_gift_summon_ignore_cap = true` 讓圖騰不佔用召喚上限**（`gifts.lua:98` 的計數會跳過它，
原版 `summon-distance.lua:808` 就這樣用）。這是必要的——否則插兩根圖騰就召不出狼。
代價是圖騰要有自己的上限（暫定 3 根，見待決 4）。

圖騰身板一律：生命低、護甲低、不吃控制（它是木頭）、`no_drops`。
敵人可以打掉它——那是圖騰流的風險，也是它強度的平衡點。

## 資源預算

| 場景 | equilibrium |
|---|---|
| 開一個附體姿態 | `sustain_equilibrium` 12–18（複驗 `M/mod/class/Actor.lua:5870`，原版 `cold-drake`／`slime`／`antimagic` 都用）|
| 一般主動精魂技 | 7–10 |
| 召喚（梟／獺／狼／野牛／沙蛇）| 10–12 |
| 插一根圖騰 | 12–14 |
| 大招（隼俯衝、鯨潮歌、鹿林蔭、象震地、禿鷲腐食、萬物化身、終末歌）| 15–20 |

**平衡是會反噬的**：失衡越高，天賦失敗率越高（`Actor.lua:5872` 的 `equilibriumChance`）。
薩滿的節奏應該是「開場插圖騰＋開附體＝失衡拉高 → 中段只能用便宜的技能 →
靠獺靈或生機圖騰把失衡壓回來」。**不准做無腦回平衡的手段**，那會拆掉整個資源設計。

## 引擎依據（全部已複驗，附行號）

| 事實 | 位置 |
|---|---|
| **類別點只在 10/20/34 級各給 1** | `M/mod/class/Actor.lua:3958-3960` |
| 職業點 +1/級、逢 5 再 +1 | `M/mod/class/Actor.lua:3951-3953` |
| `sustain_slots` 自動關掉同槽舊天賦 | `M/mod/class/Actor.lua:6426-6433`、`:6475-6480` |
| 原版互斥姿態的範本 | `M/data/talents/celestial/chants.lua:39` |
| 逐天賦冷卻降低 `talent_cd_reduction[t.id]` | `M/mod/class/Actor.lua:6885`（**減絕對回合數**，`:6887` 的 `allpct` 才是百分比）|
| `sustain_equilibrium` 是合法的持續技成本 | `M/mod/class/Actor.lua:5870-5874` |
| 失衡失敗判定 | `M/mod/class/Actor.lua:5872` `equilibriumChance` |
| 召喚上限吃靈巧 | `M/data/talents/gifts/gifts.lua:105` |
| `nature_summon_max` 可加上限 | `M/data/talents/gifts/gifts.lua:107-108` |
| `wild_gift_summon_ignore_cap` 跳過計數 | `M/data/talents/gifts/gifts.lua:98`；用例 `summon-distance.lua:808` |
| 不會動的召喚範本（果凍）| `M/data/talents/gifts/summon-melee.lua:260` |
| 召喚物回饋施法者資源的範本 | `M/data/talents/gifts/summon-melee.lua:271-277` |
| 召喚建立流程 `setupSummon` | `M/data/talents/gifts/gifts.lua:121` |
| 召喚存活時間慣例 | `combatScale(getTalentLevel(t), 5, 0, 10, 5)`，見 `summon-melee.lua` 的 `summonTime` |

40 個天賦的暫用圖示**全部實查過原版 1347 個檔案確認存在**（第一版一律借原版，不自製）。

## 跨樹的強度問題（我自己抓到的）

| # | 問題 | 在哪 |
|---|---|---|
| 1 | **全抗性三層疊加最高 61%**（龜魂 25 + 群魂共鳴 20 + 庇護圖騰 20）| [08](08-totem-peace.md) 待議 1 |
| 2 | **兩個平衡回復來源疊加**（獺靈 + 生機圖騰），可能把資源壓力整個消掉 | [09](09-totem-nature.md) 待議 1 |
| 3 | **通靈滿級 +60 精神強度 / +25% 傷害**，且「種類數」只要每技點 1 點就刷得滿 | [06](06-spirit-high.md) 待議 1 |
| 4 | **虎魂・撲殺的條件來自別棵樹**，只解鎖荒野的玩家吃不到加成 | [04](04-spirit-waste.md) 待議 3 |
| 5 | **沙毒層數由兩個來源共用**，沙蛇可能讓手動毒尾變成多餘 | [05](05-spirit-desert.md) 待議 2 |

## 待決　**← 這一輪要你回答的**

1. **五個生態系的劃分**（天空／海洋／森林／荒野／沙漠）對嗎？
   你的「…」是不是還想要別的（雪原、山岳、沼澤、地底）？
   **再加就要考慮砍圖騰或戰歌**——40 個天賦已經是既有整包職業包（35 個）的量。
2. **蠍能不能用？** 蛛形綱不是昆蟲，但這是我的判斷。不行的話替代方案寫在
   [05](05-spirit-desert.md) 待議 1。
3. **起手 5 棵／鎖 5 棵的分法**（見上）對嗎？特別是高等精魂該不該起手解鎖。
4. **圖騰上限 3 根**？還是隨天賦成長（例如根系連結 +1）？
5. **強度定位**：對標 Summoner 對嗎？
6. **戰歌影響範圍**：只影響自己與召喚物，還是也影響隊友／護衛？
7. **要不要一次做完 40 個天賦？** 我建議先做起手那 5 棵（20 個天賦）——
   那組合已經能建角、能打完一場仗，形狀驗證對了再做鎖住的 5 棵。
   工作流支援逐樹定稿、逐樹實作。
