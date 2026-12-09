# 武俠遊戲劇本專案

開放江湖 RPG 的設計、世界設定、角色、事件與劇本。

**初探篇 v0.4 已可完整遊玩，更新渡口場景美術。** 雙擊根目錄 [`開始遊戲.cmd`](開始遊戲.cmd)，或執行已打包的 `prototype/build/HuaiLi/HuaiLi.exe`。登入本機名號後可開始／繼續各自的存檔，完成送信、單挑、6 對 6 合練、領賞，再到渡口碼頭登船觀看結尾。驛站與渡口可往返，另有一次性貨箱謝禮與藥包拾取。含操作說明、設定、補給、調息、自動與手動存檔、結尾後自由行走與重玩。

直接比較地圖效果可雙擊 [`HD-2D渡口試玩.cmd`](HD-2D渡口試玩.cmd)。新版加入原創材質與分層植被、茶舍與渡船細節、冷暖薄暮燈光及原生景深／SSAO／泛光。V 對照原背景，右鍵轉動、滾輪縮放、R 重置，F2 切換展示／遊戲介面。實際渲染見 `prototype/artifacts/hd2d-v2/`，詳細限制見 [`prototype/HD2D.md`](prototype/HD2D.md)。

遊玩說明見 [`prototype/PLAY.md`](prototype/PLAY.md)，開發與測試見 [`prototype/README.md`](prototype/README.md)。來源專案可用 Godot 4 匯入 `prototype/project.godot` 按 F5。登入是本機玩家識別，無網路帳號或密碼；原開蒙、練功、捏人及美術展示保留在「試作與美術樣片」。

此版完成的是有開始與結尾的初步遊戲，完整開放江湖仍待擴充。驛站使用固定 2D 背景，渡口為 HD-2D 試作；隊伍戰採真實 3D 場景加 2D 全身人物。完整武學、世界自轉、八年養成與新版序章尚未接齊，現況見 [`tracking/progress.md`](tracking/progress.md)。

江湖自己會轉；主角是觸發者與改變者。角色有自己的勢力、目的、價值觀與愛情觀，會動用資源回應主角，也會因主角而改變；性格連動對話與武學，武學有代價，衝突可頓悟。

## 從這裡開始

| 文件 | 內容 |
|---|---|
| [design/design-bible.md](design/design-bible.md) | 設計總綱：所有設計規則與待決事項 |
| [design/combat.md](design/combat.md) | 戰鬥系統 |
| [design/art-style.md](design/art-style.md) | 美術與立繪設定指南（風格 A 定案、四段式提示詞規範） |
| [design/data-architecture.md](design/data-architecture.md) | 數據架構總覽：世界、勢力、角色、武學、事件、劇本的資料結構與 ID |
| [CLAUDE.md](CLAUDE.md) | 寫作規則與流程 |
| [bible/overview.md](bible/overview.md) | 已確定的基本設定 |

## 目錄

| 目錄 | 內容 | 狀態 |
|---|---|---|
| `design/` | 設計總綱、數據架構總覽 | v1 |
| `bible/` | 世界設定 | 九宗、十派、十門初版；其餘待填 |
| `characters/` | 角色卡 | 五名序章主要角色初版與模板 |
| `events/` | 事件 | 17 份舊序章事件；新版序章待重構 |
| `script/` | 劇本正文 | 17 份對應劇本；未全部接入原型 |
| `dialogue_spec/` | 劇本格式規格 | v1 |
| `tracking/` | 旗標、世界狀態、進度、變更紀錄 | 持續維護 |
| `prototype/` | Godot 初步遊戲、測試與素材 | 初探篇 v0.4：渡口美術重製、本機登入、雙區探索、完整任務／結尾、Windows 啟動版 |
| `archive/` | 封存廢稿 | — |
