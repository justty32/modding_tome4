# Fall from Heaven 三層 plan — session log

只列尚未完成的 open 實作狀態；完成一期就刪該項並把證據寫回 milestone／finding。

- **下一步：M0.1 → M0.2。** 先在 Manjaro 重跑現有 FFH baseline，再把 canonical state 從
  `game.ffh_ai` 移到 `game.party.ffh`，補 schema v1、舊 prototype migration 與真正 save restart。
- **阻斷 gate：G0。** 未證明 `civ_turn/unit position/log/AC sentinel` 存檔往返一致前，
  不做 L1 generator 或新內容。
- **M1 外部依賴：** 正式 importer 重跑需要恢復 FFH2 installer／Assets 到 ignored `vendor/ffh/`
  或設定 `FFH_SOURCE_DIR`；目前 committed 生成物足以做 M0。
- **使用者 gate：** 沿用 `wf/WAIT_USER.md` 的 FFH 項；只在 M5.2 自動整合全綠後請使用者判斷
  畫面、尺度與三層節奏。
