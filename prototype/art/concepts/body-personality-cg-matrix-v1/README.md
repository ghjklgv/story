# 精細 CG 身材與性格矩陣 v1（歷史概念圖）

本矩陣已停用。現行角色的性格外觀依各角色卡分別設計。

沿用已確認的 `refined-cg-fullbody-v1/` 美術質感，以內建 image_gen 逐張生成 25 張 24～26 歲成年女性全身立繪。每張原圖獨立保存。

## 看圖

雙擊 [index.html](index.html) 開啟本機預覽。可按體型、性格、胸型篩選，點圖放大；大圖模式用左右鍵切換，Esc 關閉。圖片及預覽不需要網路服務。

## 矩陣

這批是 5 種體型 × 5 種性格的 **25 個代表格**。胸型以每列輪替方式配置，涵蓋平、小、適中、大、超大；各體型與各性格中，五種胸型皆各出現一次。完整體型 × 胸型 × 性格為 125 格，本批取其中 25 格。

| 體型／性格 | 守禮 | 灑脫 | 沉靜 | 剛烈 | 重情 |
|---|---|---|---|---|---|
| 纖瘦 | [r1c1・胸型平](r1c1-slender-formal.png) | [r1c2・胸型小](r1c2-slender-free.png) | [r1c3・胸型適中](r1c3-slender-calm.png) | [r1c4・胸型大](r1c4-slender-fierce.png) | [r1c5・胸型超大](r1c5-slender-affectionate.png) |
| 勻稱 | [r2c1・胸型小](r2c1-balanced-formal.png) | [r2c2・胸型適中](r2c2-balanced-free.png) | [r2c3・胸型大](r2c3-balanced-calm.png) | [r2c4・胸型超大](r2c4-balanced-fierce.png) | [r2c5・胸型平](r2c5-balanced-affectionate.png) |
| 豐滿 | [r3c1・胸型適中](r3c1-curvy-formal.png) | [r3c2・胸型大](r3c2-curvy-free.png) | [r3c3・胸型超大](r3c3-curvy-calm.png) | [r3c4・胸型平](r3c4-curvy-fierce.png) | [r3c5・胸型小](r3c5-curvy-affectionate.png) |
| 肥胖 | [r4c1・胸型大](r4c1-plus-size-formal.png) | [r4c2・胸型超大](r4c2-plus-size-free.png) | [r4c3・胸型平](r4c3-plus-size-calm.png) | [r4c4・胸型小](r4c4-plus-size-fierce.png) | [r4c5・胸型適中](r4c5-plus-size-affectionate.png) |
| 壯碩 | [r5c1・胸型超大](r5c1-muscular-formal.png) | [r5c2・胸型平](r5c2-muscular-free.png) | [r5c3・胸型小](r5c3-muscular-calm.png) | [r5c4・胸型適中](r5c4-muscular-fierce.png) | [r5c5・胸型大](r5c5-muscular-affectionate.png) |

## 美術方向與檔案

- 材質：細膩皮膚光澤、絲綢刺繡、薄紗、金屬雕飾、玉石與精細髮絲。
- 身材：纖瘦、勻稱、豐滿、肥胖、壯碩；胸型獨立指定。
- 性格：守禮（內襯披帛）、灑脫（露肩露腰、散開衣帶）、沉靜（簡潔、腰身覆蓋）、剛烈（外甲、護具、佩刀）、重情（玉佩、折扇、柔和薄紗）。
- 覆蓋與裁片：依性格調整領口、肩袖、腰身與裙片，再按體型與胸型適配。
- `manifest.json` 記錄每格的完整條件、參考圖、生成提示詞與原圖保存路徑。

這批為美術方向範例，尚未去背、拆層、製作動作或接入遊戲。胸型、五官、體型與配件仍有生成漂移；遮蓋較多的衣裝也會降低身材差異可見度，不能視為精確尺寸樣板。可依各格編號指定保留或重做。

