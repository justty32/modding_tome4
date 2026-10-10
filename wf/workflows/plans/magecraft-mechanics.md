# Magecraft：完整機制開發

2026-10-10 使用者目標：「把他做好，填充內容，打磨到好，不要只停留在 demo。」
隨後明確修正：「不要劇情，我要的是機制。」此指示取代舊 v0.3 等手感才繼續開發的 gate。
原始碼與目前測試為真相；不把先前 83 項測試當成擴充後已通過。

Done when: 玩家可從功能區域正式取得魔術，透過有成本的研究與裝備組成多種可互相取捨的 build，
使用多樣術式、使魔、結界、轉換、英靈與令咒；各機制在真引擎、存讀檔、跨區與失敗情境
有對應證據，完成打包與部署，文件反映真實行為。測試不能證明手感，保留使用者試玩的判斷。

## 範圍與完成證據

| 機制 | 完成要求 | 證據 |
|---|---|---|
| 取得與研究 | 區域取得、付費開通；研究有素材與實際使用條件；3→8槽及新維度解鎖；不足不扣、重領不刷 | progression probe、舊角色遷移、ZIP |
| 組成術式 | 六元素、六系統、四節，有效矩陣而非硬湊全組合；至少18種有不同用途配方 | 純公式矩陣＋逐效果真引擎 probe |
| 屬性／起源／熟練 | 各自改變玩法或成本；先天數量品質不變；最差回路可藉研究與禮裝使用高階術式 | 邊界數值、穿脫、progression probe |
| 施法與回路 | 過熱、詠唱、失敗付費規則一致；擊退、投射、地面結界、使魔、轉換有真效果 | 原 regression＋mechanics probe |
| 配裝與補給 | 三種以上互有代價的禮裝；寶石與催化素材可取得、消耗與補充 | 物品使用／穿脫／背包／商購 probe |
| 從者 | 七職階有不同招式與寶具；一次一位、持久Party、佔用Od上限50–70%、死亡／解約回收、跨圖跟隨 | contracts probe＋Party ZIP |
| 令咒 | 三劃持久稀缺；召回、補魔、下一發強制即發；失敗不消耗、讀檔不重置 | contracts＋caster probe |
| 實戰取得 | 功能學院、靈脈實戰區及材料敵人；入口可達、上下層與出口走通，休息点不可反覆刷 | world probe含NPC障礙的連通性與真換圖 |
| 介面 | 清楚費用／效果／需求；取消不改；重刻需安全並花一行動；鍵盤與小視窗可用 | UI與實際技能 probe；畫面留使用者 |
| 交付 | lint、verify、所有對應probe、build、真home deploy；無測試資料混入正式包 | 指令輸出、包內容、來源比對 |

不做劇情、主線任務、過場、版權角色還原、抽卡、獨立 campaign；地圖只服務取得與實戰機制。
不以修更多 demo bug 或綠燈數量取代以上機制完成要求，不提前標示目標完成。

## 平行責任

| Agent | 檔案範圍 |
|---|---|
| full_formula | schema/formula/state、純測試 |
| full_caster | caster/resolver/timed_effects/pool |
| full_progression | progression、功能NPC對話、研究UI |
| full_summons | summoning、servant資料／天賦、契約UI |
| full_content | 功能NPC／敵人／物品／商店／敵技能 |
| full_world | zones/maps/world hook、world probe |
| full_ui | 回路盤／刻印盘／槽位天賦、UI probe |
| full_tests | mechanics與progression probe |
| full_summon_tests | contracts與Party存讀probe |
| 主agent | 載入／出生／遷移整合、獨立驗收、文檔／打包／部署 |

核心共享契約：`actor.magecraft` 只放純資料；progression與summoning各擁有子表。
`state.profile(actor)` 是公式與UI共用輸入；禮裝加成不得改先天回路，資源上限扣
`magecraft.summoning.reserved_od`，不能被ensure/refill洗掉。
正常改刻印走 `state.rewrite`，底層 `setSigil` 留給遷移與測試設定。

## 完成紀錄（2026-10-10）

- 上述機制完成；純測 613、lint 43，verify 10 selfcheck 全過。
- 真引擎逐效果、研究、服務介面、七職契約、世界往返與完整 Game 存讀最終皆 PASS，
  數量、指令與限制見 [addon README](../../../self_mods/tome-magecraft/README.md)。
- 實測修正：Party 讀檔 UID 重配、Entity callback closure、NPC 成長方案、跨層休息點原型共享、
  條件成本／退款、安全重刻、支援研究與弓士貫射。
- 已打包至 `self_mods/dist/addons/tome-magecraft-0.9.0/` 並明確執行正式 deploy。
- 未 commit／push，未碰真桌面。完整 Game 測試為同程序重載，非 OS 進程重啟。
- 畫面、手感及平衡由使用者判斷，見 WAIT_USER；不將這些主觀項目宣稱自動驗收完成。
