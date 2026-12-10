# 鎮口老槐至市集巷口

[全鎮場景](../../../../prototype/fair-duel/town/huaili-town.tscn) 已實例化 [GateToMarket 佈景](../../../../prototype/fair-duel/town/gate-to-market.tscn)。雙擊 [play-town.command](../../../../prototype/fair-duel/play-town.command) 從廟會入口開始。方向鍵／WASD 移動，金色踏查點按 E。六張截圖均為玩家實走時的 1280 × 720 探索鏡頭。

| 走位 | 實機畫面 | 現場辨識物 |
|---|---|---|
| 廟會入口 | [入口](entry.png) | 街邊民宅、通往土地祠的土路 |
| 槐下岔口 | [岔口](fork.png) | 蒸籠攤、收攤竹簍、旗繩與東側通道 |
| 老槐空地 | [樹下](tree.png) | 原老槐、根旁長凳、開敞的對峙點 |
| 土地祠前 | [祠前](shrine.png) | 原土地祠、供桌、燈籠與後院牆 |
| 回入口沿主街往南 | [花石岔路](flower.png) | 灰盒花石島、兩側路緣、沿街灰瓦民宅 |
| 市集巷口 | [市集](market.png) | 西東兩座攤棚、巷口旗繩及市場北攤預留量體 |

## 第一批素材與當時待補項目

後續已完成花島與藍布菜攤。[最新配置與實機畫面](../flower-market/README.md)。

方位對照[民居版春日原圖](../huaili-spring-v2.png)。廟前陳設取第二年入夏廟會的走位：蒸籠揭蓋、小妹看包子、攤販收竹簍，最後回老槐空地。老槐、土地祠及入口、岔口、樹下、祠前四點均核對過原座標。[劇本](../../../../script/character/ev_character_001.dialogue)

| 處置 | 素材與來源 | 本版用途 |
|---|---|---|
| 沿用 | [原鎮口場景與 SCN](../../../../prototype/fair-duel/scenery/) 的 OldLocust、ShrineOfferings、GardenWall、MarketStall、ClosingBaskets | 老槐、北界林帶、祠前供桌和燈籠、院牆、固定攤位與竹簍 |
| 沿用 | [現有 GLB](../../../../prototype/fair-duel/assets/) 的 earth-god-shrine、ringside-bench、bamboo-steamers、pennant-line、village-house | 原土地祠、樹凳、蒸籠、兩處旗繩、沿線四間民宅 |
| 沿用／材質變體 | [直段卵石路緣](../../supplement/curb-modules/straight.glb)、現有草地、土路、石板貼圖 | 五段低矮路緣使用風化石色；地表貼圖按世界尺度重複，在本批範圍邊緣過渡回全鎮灰盒 |
| 參考圖／待補 | [花石岔路](../../supplement/junction.png) | 花樹、立石、環島弧形竹籬共用既有花石島灰盒 |
| 參考圖／待補 | [前後雙棚與圓篩雜貨攤](../../supplement/stalls.png)、[藍布菜攤](../../../huaili-props/market-stall.png) | 特定攤型保留市場北攤灰盒位；其餘攤位使用已確認可載入的通用攤棚 |
| 參考圖／待補 | [槐里客棧](../../inn.png) | 市集東側後街保留暫定店址與既有量體 |

本批來源為 existing。新增的是 Godot 擺位、碰撞、局部地表材質與探索鏡頭調整。北界林帶作為鎮外遠景，東側田埂與北路保留原動線。場內玩家沿用高 1.4 公尺、半徑 0.4 公尺的灰盒角色。

## 驗證紀錄

- 尺度以 Godot 網格實量。通用攤棚原件高 2.31 公尺，廟前攤桌面高 0.795 公尺；東側市場攤按 1.12 倍放置，蒸籠底高 0.8904 公尺。旗繩原件橫跨約 5.09 公尺，只有兩端旗桿佔地。
- 用正常移動輸入和探索鏡頭連續走完上表六站，每站確認 E 踏查。全鎮回歸另走完 42 次到站。
- 樹冠在初次測試遮住祠前玩家。探索鏡頭接近土地祠時逐步轉向東側，最遠偏轉 38°，垂直視野仍為 30°。用相同路線複驗，44 個取樣畫面的玩家軀幹辨識窗內，每格至少 380／459 個像素符合玩家色。
- 八個正面阻擋測試涵蓋蒸籠攤、收市竹簍、樹凳、市集西攤、東攤、旗桿、民宅與祠牆。玩家中心停在碰撞面外 0.400 至 0.410 公尺。
- 庫存中的 ClothStall.scn 在實機呈現樹幹與樹冠。攤位改用 MarketStall.scn，重新檢視六站截圖與各段通行。
- 依新足跡同步平面資料。[結構檢查](../bundle-report.json)、[導航檢查](../nav/nav-report.json)及[瀏覽器實走](../preview/preview-qa.json)均通過；入口到 20 個地點皆可達。
