# 探索與戰鬥雙角色美術原型

依本次提供的方向，先讓一名主角與一名刀客完成「像素探索 → 高清全身切磋 → 回到庭院」循環。對話仍使用第三套獨立立繪，三種畫面以同一角色 ID 對應素材。

## 試玩

啟動 `launch.cmd`，點庭院右側的渡口刀客，選「請指教」。依她的意圖選迎擊、架招或佯攻；拆招成功後可乘勢追擊。出招期間按鈕鎖定，擊中後才結算數值。勝負頁按「收招」結束，認輸可直接返回。返回時保留庭院座標、任務、藥品與氣血，耗時與交情只結算一次。

## 美術與程式

| 表現 | 素材 | 使用位置 |
|---|---|---|
| 探索 | 四向像素小人，約 72 px 邏輯高度 | `street_sprite.gd` |
| 對話 | 透明全身立繪 | `street.gd` 的對話／人物頁 |
| 戰鬥 | 六種高清全身姿態，顯示高度約 365 px | `combat_actor.gd` |

`character_art.gd` 是素材對照表，主角、刀客、掌櫃各有固定 ID。更換素材時應對應同一人物的臉型、髮型、身材、服裝與武器；畫面節點不另外儲存戰鬥數值。掌櫃目前不參戰，沒有戰鬥圖集。

`combat.tscn`／`combat.gd` 是獨立戰鬥畫面，嵌入暫停探索的覆蓋層，接收原場景的共用資料擁有者。狀態經過進場、待命、攻擊／防禦／回氣、受擊與待命；氣血歸零則停在勝負頁，收招後才離場。數值結算沿用現有切磋規則，尚未抽成正式的全遊戲戰鬥服務。

每名戰鬥角色有待機、攻擊、防禦、受擊、回氣、敗北六張姿態，圖集為 **2 欄 × 3 列**，依橫向順序讀取。兩份來源都朝右；刀客在畫面中鏡射朝左。當前演出以姿態切換、突進／後退、受擊閃色、劍光與短暫震動畫面構成。

素材使用內建 image_gen，來源圖、精確提示詞與最終檔名存於 [art/combat-v1/prompts.json](art/combat-v1/prompts.json)。原始角色概念與素材保留，不覆蓋舊版立繪。

## 驗證

在 `prototype/` 執行：

```powershell
& "$env:LOCALAPPDATA\story-godot\Godot_v4.7.2-stable_win64_console.exe" --headless --path . --script street_test.gd --quit-after 240
& "$env:LOCALAPPDATA\story-godot\Godot_v4.7.2-stable_win64_console.exe" --path . --script combat_test.gd -- --screenshots
```

`combat_test.gd` 實際等待動畫，檢查操作鎖定、只扣血一次、拆招追擊、勝負頁、只結算一次、敗北、藥品、認輸與返回原位置。截圖輸出至 `artifacts/combat/`。原有 `street_test.gd` 以關閉演出的模式驗證任務、導航與存讀檔。

## 全身假 3D 對照試作

雙擊 `launch-volume-demo.cmd` 直接開啟左右對照，或在庭院按 Esc，選「全身角色 · 假 3D 對照」。左側是原平面素材，右側啟用網格變形與受光；可試出劍、架招、受擊、回氣及演出開關。游標會影響右側光向；待機同時有緩慢光線變化。對照頁不存寫進度，返回庭院仍保留當前位置與任務。

戰鬥亦預設開啟相同效果，上方「立體演出」按鈕可直接比較。`combat_actor.gd` 使用 24×32 細分網格，`combat_volume.gdshader` 讓上身細微呼吸／傾身、衣襬與髮尾延遲擺動，腳底保持固定；另加柔化投影與接觸陰影。光線依 UV 曲面近似計算，沒有真實法線貼圖或三維幾何，無法任意旋轉觀看背面。

`volume_test.gd` 驗證六個網格、腳底座標、效果切換、四種動作的輸入鎖定、原位置與資料保留，以及戰鬥整合。圖形模式加 `-- --screenshots` 可重建 `artifacts/volume/comparison.png` 與 24 張預覽影格，再以 `node build_volume_preview.mjs <artifacts/volume 絕對路徑>` 組合動態 PNG。

## 側身出劍九幀樣片

雙擊 `launch-sword-turn.cmd`，或從庭院 Esc 選單選「側身出劍 · 動作樣片」。原假 3D 對照頁亦有「側身出劍」入口。左側保留前版單姿態微動，右側播放新畫的待機、側身蓄勢、出劍、回身與收勢。可暫停、重播、切至 0.45 倍速、下一幀或拖曳時間軸；結束展示不變更庭院進度。

`sword_motion.gd` 使用九個姿態與各自停留時間，`sword_turn_demo.gd` 負責展示。新圖集位於 `art/sword-turn-v1/`，精確生成提示見該目錄 `prompts.json`。這版用來確認側身透視、前後遮擋與衣髮方向，尚有關鍵幀切換和細節不一致，仍需補中間幀及美術清稿；沒有直接替換目前戰鬥動作。

執行 `Godot --path . --script sword_turn_test.gd -- --screenshots` 可檢查九格素材、跨格邊界、腳底對齊、停留時間、暫停／逐幀／慢播與進度保留，並輸出畫面至 `artifacts/sword-turn/`。該目錄的 `sword-turn-animated.png` 是依實際姿態停留時間組合的動態 PNG 預覽。

## 後續範圍與限制

這是兩套遊戲角色素材加獨立立繪的可玩初版，尚無 Skeleton2D 骨骼拆件或連續逐格戰鬥動畫。庭院仍是固定二維背景，渡口已接真正 3D 的 HD-2D 試作，詳見 [HD2D.md](HD2D.md)；隊伍戰與探索任務入口見 [BATTLEFIELD.md](BATTLEFIELD.md)。四向逐格步行、身材／裝備／性格驅動的三套同步換裝仍待接入。此處不把姿態切換視為已完成骨骼動畫。
