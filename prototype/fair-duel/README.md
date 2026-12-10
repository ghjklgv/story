# 槐里槐樹下試玩

鎮口老槐樹的獨立場景在 [huaili-old-locust.tscn](scenery/huaili-old-locust.tscn)。雙擊 [play-scenery.command](play-scenery.command) 預覽，Tab 在全景與樹下鏡頭間切換。場景樹的 Clearing、ShrineCourt、MarketLane、TownEdge 分組可調整佈景，Blocking 下四個標記是入口、岔路、樹下空地及廟前的位置。

像素推擋 demo 可雙擊 [play-pixel.command](play-pixel.command)。進場會播放一次，點「推一把」、按 1 或空白鍵可重播。兩名孩子各使用 12 格透明分幀，背景由 Godot 即時渲染。[實機接觸畫面](../artifacts/fair-duel/pixel-duel-demo.png)

完整戰鬥試玩在 macOS 可雙擊同目錄的 [play.command](play.command)，或用 Godot 4.7 開啟 [project.godot](project.godot) 後按 F6 執行 duel.tscn（F5 執行主場景）。本段獨立試玩以第二年入夏的土地廟會為背景，結算停留在試玩內。

| 操作 | 效果 |
|---|---|
| 1 或點「推一把」 | 命中氣勢增加 1，上限 3。 |
| 2 或點「擋一下」 | 接普通動作減傷一半，接飛撲減傷七成。站穩後反推，氣勢 +1，石頭動搖 +2（飛撲 +3）。 |
| 3 或點「拉衣袖」 | 消耗 2 氣勢，使出重招。 |
| 結算時按 Enter 或點「再玩一次」 | 重置雙方與回合。 |

沿用 [Canvas 戰鬥原型](../combat_canvas_demo.html) 的意圖預告、架招反擊、動搖與乘勢。石頭動搖到 5 就會失去平衡，玩家立即多選一次推或拉，這一下效果為平常的 1.3 倍。乘勢用完才進入下一手。體力用完，或兩人糾纏到第十二手就鬆手。試玩使用獨立結算。

## 素材與驗證

入夏的廟會將散，兩個孩子在槐樹下為上回跌進泥坑的事拌嘴。場地以 Godot 即時渲染，人物腳邊有泥地，商販留在遠處的攤棚旁。站位依 Canvas 原型的單人前排配置，主角在左、石頭在右，兩人腳底同高。主角與石頭從各自的正、側、背 T-pose 重建，使用 Blender 的十二骨骨架。Step 帶動腿部接近，停步後 Push 伸臂推人，Guard 抬肘架住，Tug 伸手抓袖再屈肘收回。Ready、Recoil 分別用於待機與受力。兩個 Blender 來源檔在 [child-motion](../../art/prologue-scene-props/02-fair/child-motion/)，可在 Action Editor 編輯。側臉、衣袖與手掌使用封裝在 GLB 的 T-pose 貼圖。[Blender 原尺寸待機、抬臂與接觸三格](../artifacts/fair-duel/child-contact-poses.png)

- 開發測試在本目錄先執行 `godot --headless --editor --import`，再執行 `godot --headless --time-scale 10 --script res://duel_test.gd`。涵蓋勝負、平手、招式鎖定、重複輸入與重新開局。
