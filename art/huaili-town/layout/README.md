# 槐里鎮全鎮灰盒

花石岔路與藍布菜攤已實裝。[最新實機截圖與驗證](flower-market/README.md)。

鎮口至市集已整合第一批環境模型。[本批素材、待補灰盒與最新實機截圖](gate-market/README.md)。

雙擊 [play-town.command](../../../prototype/fair-duel/play-town.command) 進入廟會入口。方向鍵或 WASD 移動，Tab 切換正北俯視與跟隨鏡頭，靠近金色地點標記按 E 確認踏查。可在 Godot 4 開啟 fair-duel 專案，編輯 [huaili-town.tscn](../../../prototype/fair-duel/town/huaili-town.tscn) 並按 F6。

- [全鎮配置](town-plan.png) 標出 20 處地點、方位、比例與建議步行線。
- [五條劇情走線](story-routes.png) 依實測的街道中心線標示踏查順序。這些順序供關卡測試使用，正式任務分支和時辰由劇本決定。
- [平面試走](preview/preview.html) 可離線用方向鍵或點地移動，Debug 可顯示碰撞和互動範圍。
- [Godot 鎮口](godot-gate.png) 與[全鎮俯視](godot-overview.png) 為初版灰盒實機畫面。

## 空間依據

春日[民居版原圖](huaili-spring-v2.png)為斜視構圖。[居民配置](../supplement/residents.json)提供私塾、鐵鋪、公井、市集與兩家院落的像素錨點。按原圖相對位置轉成北上平面，將鎮域暫定為東西 100 公尺、南北 64 公尺。西北角為座標原點，東為 +X、南為 +Z。平面資料每公尺 2 px，Godot 每公尺 1 單位。原圖無量尺，建物尺寸、街寬與鎮界皆為走位測試推定。探索鏡頭垂直視野 30°、俯角約 39°，試玩視窗 1280 × 720。玩家膠囊高 1.4 公尺、半徑 0.4 公尺。

| 項目 | 處置與來源 | 本版交付 |
|---|---|---|
| 廟會入口、槐下岔口、老槐空地、土地祠前 | 沿用[鎮口場景](../../../prototype/fair-duel/scenery/huaili-old-locust.tscn)四個 Blocking 座標，各加 X 50、Z 10 公尺 | 四個可踏查標記；老槐與土地祠沿用同一模型、方位及縮放 |
| 花石岔路、西北私塾、西街茶館、東北鐵鋪、井巷、民居、市集、石家與鄭家 | 按[環境素材索引](../README.md)與民居版原圖新增灰盒 | 可編輯院牆、房舍、樹幹、水井和攤位碰撞。前後景依 3D 深度遮擋 |
| 藥鋪與客棧 | 暫定店址 | 藥鋪放在公井南側，接柴房求援路。客棧放在市集東側後街，接行旅進鎮動線 |
| 北路、東田埂、南街口 | 推定邊界 | 北路與東田埂供追騎、逃離走位。三處均止於本鎮地圖 |
| 演出與季節 | 待接劇情系統 | 本版 E 登記踏查；冬夜與廟會共用道路。室內、季節換景、NPC 與正式對話屬後續整合 |

[開蒙與傍晚問路](../../../script/home/ev_home_001.dialogue)由鄭家練武開始，傍晚到鎮口。北邊來騎與傷者往東田埂的走向分開保留。[冬夜柴房](../../../script/home/ev_home_004.dialogue)放在鄭家後院；[石家的冬天](../../../script/character/ev_character_005.dialogue)用糧倉至石家的送米路線測試。平面試走與 Godot 均允許玩家在空地自由走動。

## 驗證紀錄

平面與 Godot 共用本批地點、建物足跡和街道折線。平面資料在 [map-bundle.json](map-bundle.json)，Godot 在 Roads、Buildings、GateLandmarks、Stops 節點下保留可編輯實體。後續單獨移動其中一版，需同步另一版再驗。

| 檢查 | 實測結果 |
|---|---|
| [Bundle 結構](bundle-report.json)與[平面可達性](nav/nav-report.json) | 20 個目標皆可達，無窄縫失敗 |
| [瀏覽器走位](preview/preview-qa.json)及[逐條快照](preview/scene-snapshot.json) | Chromium 實際執行 20 條入口至地點路線，均為 ok |
| Godot 4.7.2 實體走位 | 從正常入口連續走過五條劇情線，再逐站踏查，全程 42 次抵達與 E 鍵確認通過 |
| 阻擋與鏡頭 | 鐵鋪正牆與北界實測將膠囊中心擋在距邊界 0.40 公尺處。探索與俯視兩鏡頭均已實際渲染 |
| 修正與複驗 | 依膠囊寬度修正茶館、藥鋪、糧倉與花石周邊的轉角；修正 Godot 道路資源 ID，補齊彎道接面。重跑連續走位及雙鏡頭檢視 |

素材路徑為 existing，平面圖由關卡幾何標繪，本批沒有生圖提示詞與模型費用。[工具檢測](doctor.json)另記一項未使用的工具警告：cli.agy / WARN / only a script launcher was found on PATH; its native binary is missing: /opt/homebrew/bin/agy。
