# 汪汪倖存者 — 交接文件（2026-12-02 10:40 台灣時間）

## 1. 專案目標與核心背景

- **遊戲**：汪汪倖存者，原創 HTML5 canvas roguelite 倖存者類網頁遊戲（狗狗主角、RO 風格的職業／精煉／卡片系統，但全部原創，不可使用 RO／楓之谷的美術、名稱、音樂，也不可用第三方 IP 角色）。
- **網址**：https://wangwang-survivors.pages.dev（Cloudflare Pages，push 到 main 就自動部署）
- **GitHub**：jameschen0712/dog-survivors（public）。本 repo 就是部署目錄。
- **Claude artifact**：slug `80857fa0-68af-4b8a-aef7-f3e400ecd69e`，最後版本 `1796176979-5cd7`（V0.72.0）。新帳號可能無法存取此 artifact，可忽略或重新建立。
- **技術棧**：單一 `index.html`（約 860KB，所有遊戲程式在一個最長的 `<script>` 內）、`cloud.js`（Supabase 雲端存檔／排行／RPC）、`coop.js`（組隊）、`config.js`（只放 Supabase URL + anon/publishable key）、`supabase/*.sql`、`_headers`、`privacy.html`、`version.json`、`CHANGELOG.md`（由 tools/genlog.js 從 NEWS 產生）、`WORKLOG.md`（開發紀錄，越下面越新）。
- **後端**：Supabase（project `rtdyhtgbhupblrclwpgt`）。SQL 一律由使用者自己在 Supabase SQL Editor 執行，Claude 不碰 service_role key、不用管理權限讀玩家存檔、不幫使用者登入或輸入密碼。

### 必守規範
- 一律用**繁體中文**回覆使用者。
- NEWS（更新公告）只寫玩家看得懂的內容。
- 大改動前：先研究主流遊戲做法 → 用 AskUserQuestion 給選項 → 使用者決定，不要自己亂改。
- 加成不能疊太多（之前收藏加成、冷卻都疊爆過）。
- 手機（390×844）與桌機 UI 都要截圖檢查。
- 不要在重要時刻打斷玩家（魔王戰、升級選擇等）。
- 說明文字用「公式／短句」寫法，不要長篇解釋（使用者要求）。
- 每次回覆結尾附提醒區塊（見第 3 節「使用者待辦」）。

### 部署流程（每次改版照做）
1. 在 `index.html` 改 `const VERSION='x.y.z'`，在 `const NEWS=[` 最上面加一筆 `{v,d,t,items:[['新增'|'調整'|'修正','...']]}`。
2. 寫 `version.json`：`{"v": "x.y.z"}`。
2b. **重建外語版**：`cd i18n && for l in en ja es; do node merge.js $l && node build.js ../index.html $l ../$l.html; done`（看 missing 數；en 要 0，ja/es 只剩單字圖示；新中文字串要加進 `i18n/overrides/{en,ja,es}.json`）。
3. 語法檢查：`python3 -c "import re;s=open('index.html').read();open('/tmp/main.js','w').write(max(re.findall(r'<script>(.*?)</script>',s,re.S),key=len))" && node --check /tmp/main.js`
4. `node tools/genlog.js index.html CHANGELOG.md`
5. 在 `WORKLOG.md` 尾端追加本次紀錄。
6. commit：`git -c user.name="jameschen0712" -c user.email="jameschen0712@users.noreply.github.com" commit -m "..."`，訊息結尾加：
   ```
   Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>
   Claude-Session: https://claude.ai/code/session_01DBZ22VeVYM1AutofbMqTgg
   ```
   （新帳號請改用新 session 的 attribution）
7. `git push`（Cloudflare 自動部署）。
8. （可選）用 artifact 工具 publish。

> 本檔、`tools/`、`i18n/` 都已 push 到 GitHub（public repo，之後也不要寫入玩家個資）。
> 舊環境原本把原始碼放在 `/home/claude/sprout-survivors`、部署目錄 `/home/claude/dog-survivors`，兩邊 index.html 相同。新環境直接 clone 本 repo 當工作目錄即可。

## 2. 已完成進度（本 session，V0.65.0 → V0.72.0）

| 版本 | 內容 | 主要檔案 |
|---|---|---|
| 0.65.0 | 冷卻下修（技能等級 −3%/級、JP 專注 −2%/級、各種冷卻加成降低、巔峰 cd 上限 15%）；卡片插槽武器 ≤2（神話+ ≤3）、其他 ≤1，多的卡退回卡冊；精煉武器 +4%/級、其他 +2% | index.html |
| 0.65.1 | 屬性頁只顯示數字，點 ⓘ 看公式；流派／屬性／奧義／共鳴等說明改公式寫法 | index.html |
| 0.65.2 | 連射招式削弱：子彈數減半（進位），每發最多 ×1.2（`SHOT_K`、`arrN`、`boltN`） | index.html |
| 0.66.0 | 離線收益 NPC「巡邏隊長・豆柴」（24h 上限 = 4 場通關） | index.html |
| 0.66.1 | 全部每日／每週／巡邏改伺服器時間（version.json 回應的 HTTP Date + performance.now()，`sNow()`/`tdStr()`/`twLocal()`）；舊自動離線金幣停用 | index.html |
| 0.67.0 | 斷線 >15 秒全螢幕「連線中斷」並暫停（`NETG`、`ngTick`）；登入者每日次數與巡邏改伺服器記帳（`srvGate`）；雲端存檔伺服器檢查 | index.html, cloud.js, supabase/security_v3.sql |
| 0.68.0 | 每招獨立出招動畫（24 種，`SANIM`/`animStart`/`animBody`/`animFx`） | index.html |
| 0.69.0 | 戰鬥數據回報 run_stats；怪物種族行為（蛇行/衝刺/繞圈/重擊/分裂，`SPB`/`behTick`）；免費成長通行證（每月 30 級，`bp*`）；手機震動＋打擊停頓（`haptic`/`hitStop`） | index.html, cloud.js, supabase/v4_stats_pass.sql, supabase/stats_queries.sql |
| 0.70.0 | 骨頭經濟：收藏加成 ×0.3（`COL_K`）、抽卡單抽 5／十連 45、骨頭商店（每週）、造型覺醒（外觀）、每月限定池（`MLIM`/`lpull`） | index.html |
| 0.71.0 | 新手：序章縮成 4 頁（完整版 `prof`）、取名後直接進第一關、畫面提示取代教學視窗（`G.hint`）、未通關前隱藏活動與進階玩法 | index.html |
| 0.72.0 | 獨立強化畫面（精煉／升階／升星／插卡分頁，`enhSlot`/`enhHTML`）；角色頁「背包」（`bagHTML`）；家具材料 4 合 1（`homeData()` 摺疊到 `mat.m`） | index.html |
| SQL 修正 | 存檔檢查誤判：upsert 會先觸發 BEFORE INSERT 被當成第一次上傳 → 已改成拿現有那份比；背包超量只記錄不刪；第一次上傳金幣上限 10 億；裝備 ★ 上限 5；一次性修復被誤判玩家 | supabase/security_v3.sql, supabase/v4_stats_pass.sql |

使用者已在 Supabase 執行：`security_v2.sql`、`security_v3.sql`、**修正後的** `v4_stats_pass.sql`（10:09 確認 Success）。

已驗證（用瀏覽器訪客金鑰）：tw_day/tw_week/daily_left/stat_total 正常、未登入呼叫 daily_claim/idle_peek 會被拒、cheat()/cheat_log/daily_claims/idle_state/wb_runs 訪客碰不到、pages.dev 有 Date 標頭。

### 本次也加進 repo 的工具（新環境用）
- `tools/genlog.js`（產 CHANGELOG，部署必用）
- `tools/career.js`, `tools/jobsim.js`, `tools/gearsim.js`, `tools/wbsim.js`（自動玩家模擬；career.js 用 env `SRC` `LINE` `RUNS` `TAG`，讀 /tmp/main.js、/tmp/jobsim.js，路徑需自行調整）
- `tools/pt/mob.py`（Playwright 手機截圖：`python3 mob.py "<setup JS>" "<step JS>" "shotX" "wait500"`，輸出 /tmp/pt/m_X.png；SRC 路徑寫死 /home/claude/sprout-survivors/index.html，要改）、`newbie.py`（新帳號流程）、`anims.py`（動畫總覽）
- `tools/ro/me.py`, `hptab.py`（各關血量／傷害量測）
- `tools/pgt/*.mjs`（PGlite 測 SQL：t3=存檔檢查、t4=run_stats/通行證、t5=upsert 誤判修正；需 `npm i @electric-sql/pglite`，路徑寫死要改）
- `i18n/`（翻譯管線，見下）

## 3. 未完成與卡關點

### A. 英文版（✅ V0.73.0 已上線；以下為當時紀錄）
- 管線：`i18n/extract.js`（acorn 抽出所有中文字串，NEWS 不翻）→ `i18n/build.js <src index.html> <lang> <out.html>`（讀 `i18n/dict/<lang>.json`，key=中文原文、value=譯文；模板字串用 `{0}{1}` 佔位）。
- 共 2848 個不重複字串，切成 `i18n/chunks/c00.json`～`c11.json`（中文陣列）。**已翻譯 c00～c08**（`cNN.en.json`，同長度陣列、順序對應）。**還沒翻：c09、c10、c11**。
- `i18n/chk.js cNN` 檢查長度、佔位符、HTML 標籤是否一致（c00～c08 都過）。
- 翻譯慣例：單字元技能圖示字 → 1～3 個英文字母；「億／萬」數字單位改由新函式 `bigN()` 處理（中日文用萬／億，其他用 K/M/B）——**這個 `bigN` 改動已在 index.html 但還沒正式發版**（版本號仍 0.72.0，NEWS 沒寫）。
- 還要做：
  1. 翻完 c09～c11。
  2. 寫合併腳本：把 `chunks/cNN.json` + `cNN.en.json` 合成 `i18n/dict/en.json`（`{中文: 英文}`）。
  3. 處理 7 個 regex（`node i18n/extract.js index.html` 會列出）：`/紅色圈圈/` `/子彈/` `/撞擊/` `/自爆|爆炸/` 是 deathRecap 用來比對 `G.lastHit` 的，英文版要對應譯文（我用的是 "red circle"、"'s bullet"、"'s body slam"、"Bomber's explosion"），可在 dict 放 regex key 的英文版本，例如 `"/紅色圈圈/": "/red circle/"`；`/，?傷害.*$/` 要看用途；`/function|schema cache|找不到|not exist/i` 保留原樣。
  4. `node i18n/build.js index.html en en.html`，看 missing 數量；用 `--pseudo` 或 `i18n/smoke.py` 做冒煙測試，截圖檢查英文 UI 是否爆版（英文比中文長）。
  5. 語言切換：index.html `<head>` 有轉址腳本 `ON=0`、遊戲內 `LANG_ON=false`，做好英文後才把兩個開關打開；已有存檔、沒設定語言的老玩家視為 zh-TW 不轉址。
  6. 英文版確認後再做其他 9 種（zh-CN, ja, ko, es, fr, de, it, pt-BR, ru），NEWS 不翻。

### B. 需要注意的坑
- `index.html` 很大，用 python 字串取代時每個 old 字串都要 assert 出現次數（腳本裡有 `R(a,b,n)` 習慣寫法）。
- 不要用多個 `let` 名稱跟現有衝突（例如 `NET`、`netTick` 已存在；新功能改用 `NETG`、`ngTick`）。存檔載入前就會跑到的程式要用 `var`/function 避免 TDZ（會整個洗掉存檔）。
- `fixItem` 在 loadSave 很早期執行，不要在裡面呼叫依賴 `SV` 或後面才定義的常數。
- 存檔伺服器檢查（`saves_guard`）：upsert 會同時觸發 INSERT 和 UPDATE trigger；改這個函式後要用 `tools/pgt/t5.mjs` 測 upsert。
- 有一位玩家（user_id 見 Supabase cheat_log，不寫在公開 repo）有 3.28 億金幣、背包 127 件（上限 120）。是否作弊未定；背包超過 120 可能是遊戲某處沒擋上限 → **待查 bug**（找所有 `SV.inv.push` 沒檢查 `BAG` 的地方）。
- 法師在新怪物行為下模擬勝率從 62% 掉到 50%，等 run_stats 真實數據再決定是否調整。
- iPhone 沒有 navigator.vibrate，用 `<input type=checkbox switch>` 點擊觸感（iOS 18+），效果待使用者回報。
- 背景跑的 career 模擬在環境重啟後已中斷，沒有結果需要接。

### C. 使用者待辦（每次回覆結尾都要提醒，直到完成）
1. ~~Supabase SQL~~ ✅ 全部完成。
2. Cloudflare Bot Fight Mode／流量限制：**pages.dev 網址無效，要等使用者買自訂網域後再設定**，到時候提醒。

### D. 使用者要求但還沒開始的
- 背包上限 bug 調查（見 B）。
- 之後的變現：月卡（只給便利不給戰力）、上架 Google Play（Capacitor 打包、離線內建、推播），使用者說「等做完整再看」。
- 舊待辦：組隊時隊友沒有出招動畫。

## 4. 下一步明確行動（Next Steps）

1. **環境準備**：`git clone https://github.com/jameschen0712/dog-survivors` 當工作目錄；`cd i18n && npm i acorn`；確認 `node i18n/chk.js c08` 正常。先用部署流程第 3 步確認 index.html 語法 OK（目前多了未發版的 `bigN`）。
2. **翻完英文**：依序讀 `i18n/chunks/c09.json`、`c10.json`、`c11.json`，寫 `c09.en.json`～`c11.en.json`（同長度、佔位符與 HTML 標籤一致，每份跑 `node i18n/chk.js cNN`）。然後寫合併腳本產 `i18n/dict/en.json`，處理 regex key，`node i18n/build.js index.html en en.html`，把 missing 補到 0。
3. **測試與上線英文版**：用 Playwright 截圖英文版（手機＋桌機：選狗、主城、出戰頁、戰鬥、升級選擇、強化畫面、背包、設定），修爆版；確認後打開 `ON`/`LANG_ON`，發 V0.73.0（NEWS：新增英文版；也包含 bigN 數字單位），照部署流程 push。完成後回報使用者並詢問是否接著做其他 9 種語言，以及要不要先查背包超過 120 件的 bug。


## 配樂
- 原創曲譜在 `tools/music/songs.py`，用 `python3 tools/music/gen.py [曲名]` 產生 `audio/*.mp3`，再把印出的長度貼回 index.html 的 MLEN，並把 musLoad 的 `?v=` 加 1。
- 不可模仿楓之谷／RO 的旋律；只參考「每張地圖一聽就知道在哪」的配器思路。

- 2026-12-02：使用者已在 SQL Editor 執行 `supabase/v5_char_guard.sql`（每隻狗狗用 cid 比對等級，修換狗狗誤判「存檔已修正」）。
