#!/usr/bin/env bash
# 把一棵技能樹的 DeepSeek 注入 prompt 組裝出來。
#
# DeepSeek 走的是純 HTTP API：文字進、文字出，讀不到 repo。所以三塊附件
# （設計規格 / 數值基準 / 真實範本檔）必須整份塞進 prompt。這支就是幹這個的。
# 規矩見 wf/workflows/class-and-talents/04-deepseek.md。
#
# 用法：
#   tools/deepseek-prompt.sh <樹設計文件> [輸出檔]
#   tools/deepseek-prompt.sh wf/workflows/specs/class-pack/shaman/01-spirit-sky.md
#
# 產出可以直接貼進 DeepSeek，或：
#   curl -s https://api.deepseek.com/chat/completions \
#     -H "Authorization: Bearer $DEEPSEEK_API_KEY" -H 'Content-Type: application/json' \
#     -d "$(jq -Rs '{model:"deepseek-v4-pro",messages:[{role:"user",content:.}]}' < out.md)"

set -euo pipefail
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"

SPEC="${1:?用法: $0 <樹設計文件.md> [輸出檔]}"
OUT="${2:-/tmp/deepseek-prompt-$(basename "$SPEC" .md).md}"
[ -f "$SPEC" ] || { echo "找不到設計文件: $SPEC" >&2; exit 1; }

BALANCE="$ROOT/wf/workflows/class-and-talents/03-balance.md"
# 範本一：本 repo 自己的 addon 天賦檔。示範 newTalentType、addon 檔案結構、
#          繁中註解密度，而且它的數值全部用 combatTalentScale（稽核判定「符合基準」）。
REF_ADDON="$ROOT/self_mods/tome-class-pack/data/talents/spells/hexcraft.lua"
# 範本二：原版 summon-melee。同時含「會動的」War Hound 與「不會動的」Jelly（never_move）,
#          後者正是圖騰要照抄的形制。召喚一律走 setupSummon / checkMaxSummon / incStats。
REF_SUMMON="$ROOT/vendor/t-engine4/modules/tome/data/talents/gifts/summon-melee.lua"

for f in "$BALANCE" "$REF_ADDON" "$REF_SUMMON"; do
    [ -f "$f" ] || { echo "缺附件來源: $f" >&2; exit 1; }
done

{
cat <<'HEADER'
你是 Tales of Maj'Eyal (ToME 4, 1.7.6) 的 addon 開發者，用 Lua 5.1 / LuaJIT 寫天賦定義。

## 任務

照〈附件 A〉的設計規格，產出**一個完整的 `.lua` 檔**：一個 `newTalentType` 加上它底下的
所有 `newTalent`。這個檔案會被放進 addon 的 `data/talents/gifts/` 並由
`hooks/load.lua` 用 `ActorTalents:loadDefinition()` 載入——載入與註冊那部分**不用你寫**。

## 硬性要求

1. **只回傳 Lua 原始碼。** 不要解釋、不要前言、不要結語、不要 markdown 圍欄。
2. 每個 `newTalent` 都必須顯式寫 **ASCII 的 `short_name`**，前綴照〈附件 A〉指定
   （薩滿是 `CP_SH_`）。絕對不要讓引擎從中文名生 id——中文會生出非 ASCII 的
   `T_...` 常數，之後誰都引用不到。
3. **不准使用〈附件 B〉數值基準與〈附件 C〉範本檔裡沒有出現過的 API。**
   真的需要別的東西，就在該處留一行 `-- TODO(api): <你想要什麼>`，不要自己發明函式名。
4. **所有數值都要用 scale 函式**（`combatTalentScale` / `combatTalentLimit` /
   `combatTalentMindDamage` / `combatScale` …），**不准寫死常數**。
   參數直接照〈附件 A〉寫的那組，不要自己另外挑。
5. 每個天賦把數值包成具名函式（`getDamage` / `getDuration` / `getPower` …），
   **`info` 與 `action` 必須呼叫同一個**，讓描述永遠等於實際效果。
6. `info` 用**繁體中文**，語氣照〈附件 C1〉。天賦名與技能樹名也直接寫繁體中文。
7. 照〈附件 C1〉的檔案結構、註解密度、`local DamageType = require "engine.DamageType"`
   這類開頭寫法。**註解寫「為什麼」，不要複述程式碼在做什麼。**
8. 召喚類天賦的**結構**照〈附件 C2〉（`incStats` 吃 `combatMindpower`、`summon_time`、
   `on_pre_use` 檢查 `canBe("summon")`、`NPC.new{...}` 的欄位組成）。
   **但兩個 helper 的呼叫方式不一樣，見〈附件 D〉——照 C2 直接寫 `setupSummon(...)`
   會產出跑不動的程式碼。**
   - **會動的召喚**（梟靈、狼靈、獺靈、野牛靈、沙蛇）照 C2 的 **War Hound**。
   - **不會動的圖騰**照 C2 的 **Jelly**：`never_move = 1`、`cant_be_moved = 1`、
     `wild_gift_summon_ignore_cap = true`、`is_shaman_totem = true`，並用
     `resolvers.talents{ [<光環天賦>] = self:getTalentLevelRaw(t) }` 讓它每回合自己放技能。
     圖騰自己用的那個光環天賦請在**同一個檔案**裡定義，並設 `hide = true`。
9. 〈附件 A〉裡標為「上限」「最多計 N」的一律要實作出來，並且**寫進 `info` 描述**。
10. 〈附件 A〉的「驗收探測」欄位是這個檔案之後會被怎麼測。照著它保證你的實作可觀測——
    需要的話在關鍵路徑加 `print("[CP-SH] ...")`，但**不要**留下會每回合刷屏的 print。

## 這個 addon 的三個環境限制（違反會靜默壞掉）

- addon 的 `data/` 掛在私有的 `/data-class-pack/`，**不是**模組的 `/data`。
  所以檔案之間**不能用 `require`**，要串檔請用 `load("/data-class-pack/talents/...")`。
  但單一檔案內不需要串檔，這條只在你想拆檔時才相關——**請不要拆檔，一棵樹一個檔**。
- `require "engine.DamageType"` / `require "engine.Map"` 這類**引擎模組**照常可以 require。
- timed effect（`EFF_*`）**不要**在這個檔案裡定義。需要新的 timed effect 時，
  照〈附件 A〉的名字直接 `self:setEffect(self.EFF_CP_SH_XXX, ...)` 使用即可，
  定義由整合者另外寫。但請在檔案**最後**用註解列出你用到的所有 `EFF_CP_SH_*`
  以及各自需要哪些欄位，例如：
  `-- EFF_CP_SH_SERPENT_VENOM: { stacks, power } 每回合自然傷害，最多 4 層`

HEADER

echo "## 附件 A：這棵樹的設計規格"
echo
echo '```markdown'
cat "$SPEC"
echo '```'
echo
echo "## 附件 B：數值基準（唯一的數值來源）"
echo
echo '```markdown'
cat "$BALANCE"
echo '```'
echo
echo "## 附件 C1：本 repo 的真實 addon 天賦檔（檔案結構與註解風格照這份）"
echo
echo '```lua'
cat "$REF_ADDON"
echo '```'
echo
echo "## 附件 C2：原版召喚天賦（會動的 War Hound + 不會動的 Jelly，兩種形制都照這份）"
echo
echo '```lua'
sed -n '20,305p' "$REF_SUMMON"
echo '```'

echo "## 附件 D：這個 addon 提供的自訂 API（**優先於附件 C2 的寫法**）"
cat <<'APIDOC'

下面這些是 `superload/mod/class/Actor.lua` 掛在 Actor 上的 method，
天賦檔一律用 `self:xxx()` 呼叫。

### 為什麼不能直接用原版的 `setupSummon` / `checkMaxSummon`

`engine/interface/ActorTalents.lua:31-45` 的 `loadDefinition` **每次呼叫都建一個新 env**。
原版 `data/talents/gifts/gifts.lua:121` 的 `setupSummon` 是宣告在「原版那一串 `load()`
共用的那個 env」裡的 global，**不在 `_G`**——所以本 addon 另外載入的天賦檔看不到它。
直接寫 `setupSummon(...)` 會在執行期得到 `attempt to call a nil value`。

（實裝過的第三方 addon `verdant` 的解法是自己再複製一份；本 addon 改掛在 Actor 上。）

### 可用的 method

| 呼叫 | 回傳 | 說明 |
|---|---|---|
| `self:shamanSetupSummon(m, x, y [, no_control])` | `m` | **取代 `setupSummon`**。原版同一套流程（resolve、forceLevelup、addEntity、繼承 inc_damage/resists_pen/免疫、加進隊伍）|
| `self:shamanCheckMaxSummon([silent [, div]])` | `full, nb, max` | **取代 `checkMaxSummon`**。語意相同：**回傳 true 表示「已達上限、不能再召」**。上限吃靈巧 |
| `self:shamanSpiritTypes()` | number | 已學會的精魂天賦**種類數**（靠天賦上的 `is_spirit` 旗標計數）|
| `self:shamanSpiritLevels()` | number | 已學會的精魂天賦**等級總和** |
| `self:shamanSpiritTypesOf(element)` | number | 同上但限定 `"sky"/"sea"/"forest"/"waste"/"desert"` |
| `self:shamanTotems()` | table | 場上屬於自己的圖騰清單（靠 `is_shaman_totem` 旗標）|
| `self:shamanTotemMax()` | number | 圖騰上限（預設 3）|
| `self:shamanCanPlaceTotem([silent])` | boolean | 還能不能再插一根。**插圖騰的天賦要在 `on_pre_use` 檢查這個** |

### 兩個必填的旗標

- **每個精魂天賦**都要帶 `is_spirit = true` 與
  `spirit_element = "sky"/"sea"/"forest"/"waste"/"desert"`（照〈附件 A〉那棵樹的系別）。
  高等精魂那棵樹全靠這兩個欄位運作，漏了就整棵樹失效。
- **每個圖騰召喚物**（`NPC.new{}` 那個表）都要帶 `is_shaman_totem = true`。

### 召喚範例（把 C2 的 War Hound 改成本 addon 的寫法）

```lua
    on_pre_use = function(self, t, silent)
        if not self:canBe("summon") then
            if not silent then game.logPlayer(self, "你無法召喚——力量被壓制了。") end
            return false
        end
        return not self:shamanCheckMaxSummon(silent)   -- ← 不是 checkMaxSummon(self, silent)
    end,
    ...
    action = function(self, t)
        ...
        local NPC = require "mod.class.NPC"
        local m = NPC.new{ ... }
        self:shamanSetupSummon(m, x, y)                -- ← 不是 setupSummon(self, m, x, y)
        return true
    end,
```
APIDOC
echo
echo
cat <<'FOOTER'
## 再說一次

只回傳 Lua 原始碼。第一個字元就是 Lua。
FOOTER
} > "$OUT"

echo "已產出: $OUT ($(wc -l < "$OUT") 行, $(wc -c < "$OUT") bytes)"
