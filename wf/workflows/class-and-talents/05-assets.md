# 5 美術 — 天賦圖示與施放特效

← [class-and-talents](README.md)

`agy` 的通用坑（存到自己的 scratch、宣稱成功但沒產檔、透明度驗收）全在
[agent-driving/assets.md](../agent-driving/assets.md)，**先讀那份**。
這裡只寫「天賦圖示」特有的東西。

## 兩類資產，兩條路

| 資產 | 怎麼來 | 誰驗 |
|---|---|---|
| **天賦圖示**（升級畫面與快捷列的小圖）| `agy` 生圖，或直接借原版 | 使用者肉眼 |
| **施放特效**（粒子、閃光、音效）| **自己寫 Lua**，粒子本來就是 Lua 不是圖 | 使用者肉眼（真桌面）|

音效沒有生成管道，只能借原版（`agy` 沒有音訊能力，實測問過）。

## 第一版一律先借原版圖示

原版有 1347 個 64×64 的天賦圖示（`vendor/t-engine4/modules/tome/data/gfx/talents/`，
2026-08-09 實查）。**新職業的第一版一律從裡面挑**，理由：

- 零成本、零風險，`image = "talents/war_hound.png"` 一行就好；
- 讓審核聚焦在「天賦好不好玩」，不要被半成品美術干擾；
- 等玩法定稿再補自製圖，避免圖畫完了天賦被砍。

設計文件的每個天賦都要填一個**暫用原版圖示**。挑圖用檔名 grep 就好
（`ls vendor/.../gfx/talents/ | grep -i wolf`）。

## 要自製圖示時

規格（照原版實測）：

- **64×64 PNG，要有 alpha**；
- 放 `overload/data/gfx/talents/<prefix>_<name>.png`。
  `overload/` 是 prepend 掛在 VFS 根，**撞名會靜默覆蓋原版、全遊戲生效**，
  所以檔名一律加職業前綴；
- 生圖時要求**純洋紅 `#FF00FF` 實心底**，再用
  `magick in.png -fuzz 12% -transparent '#FF00FF' out.png` 去背——
  這是 agent-driving/assets.md 實測「一次成功」的做法；
- 驗收用 `magick x.png -alpha extract -format 'min=%[fx:minima*255]\n' info:`，
  **`min` 必須是 0**。看到 `srgba` 就收工是錯的，那只證明通道存在。

## 無頭能證明什麼、不能證明什麼

這條線要劃清楚，否則會浪費使用者的時間去看 AI 就能查的東西。

| 無頭（AI 自己驗）| 真桌面（使用者肉眼）|
|---|---|
| 圖檔存在、路徑對、尺寸 64×64、alpha `min=0` | 圖好不好看、風格一不一致 |
| `image` 欄位指到的檔案真的在 VFS 裡 | 圖示在快捷列上認不認得出來 |
| 粒子程式碼有被呼叫到（塞 `print` 驗）| 特效好不好看、會不會擋住畫面 |
| 沒有撞名覆蓋原版（`ls overload/` 對照原版檔名）| 特效跟天賦的感覺搭不搭 |

**AI 不讀截圖判斷畫面**（[AGENTS.md](../../../AGENTS.md) 鐵律 6）。
截圖照產，但那是給使用者看的。

## 送審

一次送一批，用 `SendUserFile` 直接 render，附一行說明是哪個天賦的圖。
不要一張一張問。

施放特效沒辦法用截圖審——**特效是動的**。那要走
[06-acceptance.md](06-acceptance.md) 的「真桌面審查」。
