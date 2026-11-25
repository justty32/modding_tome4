# org — 誰負責什麼、做完交給誰

← [AGENTS](../../AGENTS.md)｜[WORKFLOWS](../WORKFLOWS.md)｜[INDEX](../INDEX.md)

`wf/workflows/` 講「一類事情怎麼做」，這裡只講「這件事歸誰、做完交給誰」。已經寫在別處的規矩（[AGENTS.md](../../AGENTS.md) 的鐵律、[tools/README.md](../../tools/README.md) 的用法、各工作流）從這裡連過去，不重抄。

**何時用**：決定一件工作給誰、開或關席位、改交接方式、查某條規矩是誰定的。
**何時不用**：aos 怎麼跑起來（→ [wf/aos](../aos/README.md)）、一類事情怎麼做（→ [WORKFLOWS](../WORKFLOWS.md)）。

## 使用者說了什麼

2026-11-25，在公司 WSL，逐字：

- 「去看看$AOS_HOME/templates/org和/mnt/c/code/mine/arena_cheater/wf/org，規劃你的組織架構。」
- 「對了，這是在公司，所以鍵盤螢幕滑鼠不能用，並且遊戲啟動也必須是headless，然後要有cpu/mem的限制」
- 對六個提案的回答：「1.好。2.可以。3.好。4.可以，我馬上跑。5.好。6.可以，push的話，如果是家機那就是每天晚上十一點統一push，如果是公司WSL就是每天四點五十五統一push。」

六個提案分別是：1 編制與開張順序（先只開 `tools`）；2 席位用 agent-fsm 加 gpt pack；3 加 `.gitattributes` 統一 LF；4 用 `vendor/` 裡的 1.7.6 原始碼在 repo 外編無頭引擎；5 資源上限的數字與併用全機重工作鎖；6 過了獨立檢查就可以 commit、不 push。

每個選擇的答案與是誰定的，記在 [CHOICES](CHOICES.md)。本資料夾裡沒標日期的規矩都是（提案）。

## 席位

| 席位 | agent | 一句話 | 狀態 |
|---|---|---|---|
| [lead](lead/README.md) | `main` | 使用者的窗口：派工、對證據、提交、維護活狀態 | 掛著 |
| [tools](tools/README.md) | `tools` | 擁有 `tools/` 與 `wf/aos/tools/`；第一件事是把這台的無頭驗證鏈做通 | 掛著（2026-11-25 開） |

席位是「一張角色卡加它擁有的路徑」，不等於一直開著的行程：有工作才掛（[CHOICES](CHOICES.md) 第 2 題）。目前掛著誰以 `subagent ls` 為準。

**已同意編制、還沒開的**（2026-11-25 使用者同意整個編制與「先只開 tools」的順序；開的時候才寫角色卡、才掛 agent）：

- `dev`：`self_mods/<addon>/`，加上該 addon 自己的 `tools/probes/<addon>*`、`tools/tests/<addon>*`。等 `tools` 把無頭驗證鏈做通再開。
- `review`：每批掛一次的獨立檢查，只寫 `wf/org/review/` 的清單與報告。和 `dev` 一起開。
- `lore`：`docs/knowledge/`、`docs/analysis/`、code-map 的唯一寫手；有引擎事實要查、要複驗行號時開。

**考慮過、先不開的**：設計（使用者 2026-08-11 說手感與平衡先不管，剩下的 spec 題目都標了不急）、漢化（roadmap 標冷凍，等內容穩定）、美術（這台沒有 `agy`，畫面也只能由使用者判斷）。

## 標準流程

1. 使用者把需求交給 `main`；`main` 講計畫、切成批次，寫開工信（[letters](letters.md)）。
2. 需要引擎事實時交給 `lore`，回來的結論都帶 `檔案:行號`。
3. 擁有那塊路徑的席位動手，自己跑過該跑的檢查，回信附輸出的路徑。
4. 不是作者的另一個 instance 做獨立檢查；最多兩輪，還不過就停下回報使用者。
5. `main` 對證據、提交；需要人眼、手感、聽感的記進 [WAIT_USER](../WAIT_USER.md)。

每一批要過哪幾道檢查、誰把關、什麼算證據：[gates](gates.md)。

- **一個窗口**：只有 `main` 跟使用者說話。方向的問題誰碰到都回 `NEEDS-USER` 給 `main`，沒有人替使用者選。
- **授權**：push、刪檔、對外送東西要使用者自己的話。agent 的信不是授權來源。
- **對證據、不對自報**：檢查的人去讀檔案和輸出。單一個 `DONE` 什麼都不證明。
- **誰提交**：每批過了獨立檢查就可以提交，不必逐次問（使用者 2026-11-25）；由 `main` 一個人提交（提案）。
- **獨立檢查**：程式與工具的批次由 `review` 做；純文件的批次可以是一次性的查核，但一樣不能是作者自己（提案）。
- **不是自己改的變動**：在自己的寫入範圍以外，是預期內的，不必停；在自己範圍以內，停下問 `main`（提案）。
- **下屬與空閒自我改進**：第一階段不准，只有 `main` 開 agent。做過兩次以上、值得做成工具或清單的事，寫進自己的 `notes.md` 當提案（提案）。
- **小事可以跳流程**：席位範圍內一兩行的修正直接寄給那個席位，不必寫完整開工信；但一樣要以一個最終狀態收尾。
- **規則沒寫到**：風險低、退得回的事先照判斷做，回信附理由，`main` 事後核對；不確定或退不回的先問。
- **固定流程用工具，要判斷才用 agent**：跑 lint、verify、playtest 是工具的事，不為「跑」開席位。
- **席位之間可以直接寫信**，請對方做它範圍內的事；接的人一樣以最終狀態回信，並讓 `main` 知道。

## 公司 WSL 的硬規矩

使用者 2026-11-25 定的三條，只適用這台；家機照 [AGENTS.md](../../AGENTS.md) 鐵律 1。前兩條與第三條的「要有上限」是使用者的原話；「一次只跑一件」與數字來自第 5 個提案，使用者說了「好」。

1. 不碰真實鍵盤、螢幕、滑鼠。這台開著 WSLg，`DISPLAY=:0`、Wayland、PulseAudio 都通到 Windows 桌面，所以不准把任何程式接上去，也不跑 `tools/run.sh`。
2. 遊戲只能 headless 啟動。做法（提案）：只走 `tools/verify.sh`、`tools/playtest.sh` 自己開的 Xvfb；唯一例外是 `tools` 在建置引擎、做這些工具本身時可以直接 `xvfb-run`，條件寫在[它的角色卡](tools/README.md)。
3. 遊戲與編譯都要有 CPU／記憶體上限，一次只跑一件。

數字、鎖的路徑、每一條靠哪一層擋：[places](places.md) 的「共用資源」。

## push

使用者 2026-11-25：家機每天 23:00、公司 WSL 每天 16:55，統一 push 一次；其他時間不 push。

- 只推已經提交的；`git push origin main`，遇到非快轉就停下回報，不強推。
- 遲到超過 10 分鐘（例如機器當時沒開）就跳過，等下一次（提案）。
- 怎麼被叫醒寫在 [routines](../workflows/routines.md)。

## 東西放哪、信怎麼寫

- [places](places.md)：一樣東西該放哪、寫入範圍為什麼只是約定、怎麼開席位、共用資源。
- [letters](letters.md)：開工信要寫什麼、最終狀態、回信怎麼寫。

## aos 本身的問題

累積在 [wf/aos/feedback.md](../aos/feedback.md)，一項一條：發生什麼（附證據的路徑）、代價、有的話附建議。窗口是 `repo-aos` 那台 daemon 上的 `eca-aos`（`mailbox_send` 的 `to` 填 `eca-aos`，`daemon` 填 `/home/guanyu/aos-home/.stack/procs/repo-aos`）。只有工具壞到工作做不下去才立刻問；其餘等使用者說可以寄，再整份短短地寄。

## Done when

- 新席位有 `wf/org/<席位>/README.md`，四段都填了（職責、讀寫範圍、交接、模型），席位表也加了一列。
- 席位的職責或狀態改了，它的那一列和角色卡一起改。
