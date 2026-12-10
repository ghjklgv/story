# CLAUDE.md — 武俠遊戲劇本專案

每次接手本專案先讀本檔，再讀 `design/data-architecture.md`（資料結構總覽）與 `design/design-bible.md`（設計規則）。動筆前依任務讀取相關設定。

## 專案定位

- 類型：開放江湖 RPG（Godot 4，HD-2D，全身立繪對話）
- 本 repo 包含設計、設定與劇本；`prototype/` 另放 Godot 可玩原型、測試與美術素材，原型內容不自動成為正式設定；`tools/` 放專案檢查工具
- 核心：世界自轉、主角是觸發者與改變者；角色有自己的盤算並會主動出手；角色與勢力會因主角而改變；性格連動對話與武學；武學有代價，衝突可頓悟
- 劇本總量不設上限，以完成度分層（L1～L4）管理
- `archive/` 是封存的廢稿，不得引用其設定

## 角色分工

| 角色 | 職責 |
|---|---|
| 總編劇（Devin） | 定方向、審稿、拍板；所有上層設定變更以他的決定為準 |
| Claude | 執筆、資料管理、一致性檢查、維護 tracking |

## 真相來源（優先順序由高到低）

1. `design/design-bible.md` 設計總綱
2. `bible/` 世界設定
3. `characters/` 角色卡
4. `events/` 事件檔
5. `script/` 劇本正文

下層與上層衝突時以上層為準。改上層須先經總編劇同意，並記錄於 `tracking/changelog.md`。設計總綱第 9 章的待決事項，未拍板前不得自行假定並寫入正式設定。

## 目錄

| 目錄 | 內容 |
|---|---|
| `design/` | 設計總綱、數據架構總覽、戰鬥系統 |
| `bible/` | 總覽、世界時間線、勢力、武學、地理、名詞表 |
| `characters/` | 角色卡（一人一檔） |
| `events/` | 事件檔，依類型分子目錄 |
| `script/` | `.dialogue` 正文，路徑對應事件 |
| `dialogue_spec/` | 劇本格式規格 |
| `tracking/` | 旗標、世界狀態、進度、變更紀錄 |
| `archive/` | 封存廢稿 |
| `tools/` | 專案檢查工具（不是遊戲程式碼），例：`tools/check_links.py` 依賴檢查 |

## 寫作前必讀

| 任務 | 必讀 |
|---|---|
| 生成、續作、補件或重製美術素材 | 每次開工前讀完[素材生成規範](design/asset-generation.md)，再核對本批原圖、劇本、庫存與交付規格。 |
| 寫事件 | `dialogue_spec/cheatsheet.md`、`events/action-templates.md`、設計總綱第 1、2、8 章、`events/_template.md`、相關角色卡、`bible/world-timeline.md`、`tracking/world-state.md` |
| 寫劇本正文 | `dialogue_spec/cheatsheet.md`、事件檔、出場角色卡、`characters/_generic-npcs.md`、`dialogue_spec/format.md`、`tracking/flags.md` |
| 建角色 | 設計總綱第 3～5 章、`characters/_template.md`、所屬勢力、`bible/martial-arts.md` |
| 建勢力 | 設計總綱第 4、6 章；先定核心武學再推導行事 |
| 建武學 | 設計總綱第 5～7 章、`bible/martial-arts.md` |
| 一致性檢查 | 全部 tracking 檔 + 待查內容 + 相關角色卡 |

## 寫作完成後必做

1. 新變數登記到 `tracking/flags.md`
2. 新名詞登記到 `bible/glossary.md`
3. 影響世界走向的結果更新到 `tracking/world-state.md`
4. 更新 `tracking/progress.md` 的層級
5. 連鎖影響回寫到相關角色卡（命運線）與勢力條目
6. 新增劇本變數、系統呼叫或通用行動模板時，同步更新 `dialogue_spec/cheatsheet.md`
7. 新增或修改資料結構、ID、勢力時，同步更新 `design/data-architecture.md`
8. 執行 `python3 tools/check_links.py .`，處理新出現的斷線與未登記變數

## 命名規則

| 項目 | 規則 | 範例 |
|---|---|---|
| 角色 ID | 英文 slug | `zhang-san` |
| 泛用 NPC | `npc_` | `npc_guard` |
| 勢力 | `fac_` | `fac_xxx` |
| 武學 | `ma_` | `ma_xxx` |
| 地點 | `loc_`、區域 `reg_` | `loc_home_manor` |
| 世界時間線事件 | `wt_` + 三位數 | `wt_001` |
| 事件 | `ev_類型_` + 三位數，類型同 `events/` 子目錄名 | `ev_home_001`、`ev_character_001` |
| 傳聞／書信／見聞 | `rum_`／`ltr_`／`note_` | `rum_012` |
| 消息（知情紀錄） | `info_` | `info_shahe_massacre` |
| 文字 | UTF-8，繁體中文，全形標點 | |

## 文風規則

- 古典白話，偏金庸、古龍之間；避免現代網路用語與過度文言
- 對白必須符合角色卡當下狀態的「說話風格」
- 關鍵對話依主角性格寫 2～4 種語氣版本，且必有預設版
- 「嘴角微微上揚」「眼中閃過一絲」這類 AI 慣用描寫一律不用；同類開場句式不得重複
- NPC 不解說世界觀，只講他關心的事
- 主角男女皆可：涉及主角的稱呼一律使用性別變數，不得寫死
- 每個事件表層內容 3 分鐘內讀完

## 禁止事項

- 未經總編劇同意，不得新增或更改：江湖大勢、勢力、主要角色、核心武學、世界時間線大事件
- 不得寫「站著等主角」的角色，或「不觸發就不發生」的世界事件（教學事件除外，須標註）
- 不得讓角色核心信念在沒有重大事件的情況下改變
- 不得讓特例無代價存在
- 不得刪除或改寫 L4 內容，只能提出修改建議
