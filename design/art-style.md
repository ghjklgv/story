---
status: v1
updated: 2026-12-09
---
# 美術與立繪設定指南（風格 A 定案）

成年女性角色的胸型與體型組合（一般 25 格、特殊 5 格），依[成年女性角色身材最高規格](adult-body-spec/README.md)驗收。所有角色的性格外觀均逐角設計。在角色卡第 10 節記錄觸發變化的性格或事件、穿著與外貌的具體改動，以及角色選擇這樣打扮的原因。同一性格可因人而有不同表現；同一角色的換裝對照共用身形底稿與站姿。

本檔規範開放江湖 RPG（Godot 4，HD-2D，全身立繪對話）的統一畫風、角色剪影準則，以及由角色卡第 10、11 節轉譯為 AI 生圖提示詞的標準四段格式。武學外觀與場景小人美術成本分層見 `design/design-bible.md` 第 6.5 節。

---

## 戰鬥角色畫風（定稿）

戰鬥人物以[赤焰紅翎第三版待機圖](../prototype/art/concepts/chiyan-hongling/battle-ready-v3.png)為畫風基準。製作其他角色時，以該角色自己的定稿立繪校對臉型、身材、髮型與服飾，沿用日系半厚塗與擬 3D 的細緻明暗。髮絲保留成束的層次，皮革呈柔光，金屬邊緣呈清楚的窄高光。

姿勢與武器依各角色的戰鬥方式設計。縮到實際戰場尺寸時，核對視線、雙手、武器與腳步的輪廓是否清楚。赤焰紅翎的[黑風坡預覽](../prototype/art/concepts/chiyan-hongling/heifeng-battle-preview-v3.png)採 1280 × 800 畫面、人物高約 160 px，供比對顯示效果。

## 一、畫風錨點（通用立繪・純美術技法版）

通用風格 A 立繪的提示詞最前面貼上此段，確保跨角色筆觸、紙紋、光影與比例統一。戰鬥角色依上節定稿製作。採純美術技法描述，不引用第三方遊戲名稱，避免觸發版權過濾。

```
Hand-drawn flagship character concept art in loose graphite pencil hatching and luminous translucent watercolor washes on warm textured ivory paper,
Tang-dynasty Chinese wuxia fantasy world,
stylized elongated heroic proportions, expressive sharp East Asian features,
dramatic warm-and-cool side lighting with atmospheric shadows,
rich painterly brushstrokes, subtle parchment paper grain,
full-body standing portrait for visual-novel dialogue,
plain warm ivory paper background, high detail on layered fabric folds and hands
```

| 關鍵詞 | 用意 |
|---|---|
| `loose graphite pencil hatching and luminous translucent watercolor washes` | 確立手繪鉛筆排線＋透明水彩厚塗的核心質感，避開美漫粗黑線與泛濫的二次元平塗 |
| `Tang-dynasty Chinese wuxia fantasy world` | 錨定大胤架空唐宋底色（交領儒衫、唐制武袍、直劍與唐刀、布質束腰） |
| `dramatic warm-and-cool side lighting` | 以暖光高光配冷色衣褶陰影拉出立體感，與 HD-2D 場景光影契合 |
| `plain warm ivory paper background` | 純色淡象牙紙底，便於去背放進全身立繪對話介面 |

---

## 二、負面提示詞（全遊戲共用）

```
thick black comic outlines, flat cel shading, western comic style, generic mobile-gacha anime style,
stiff gate-guard pose, generic NPC face, modern clothing, western belt buckles,
Japanese kimono, Japanese samurai armor, katana, Qing dynasty queue hairstyle,
muscular bodybuilder, fantasy glowing effects, cluttered background,
extra fingers, deformed hands, text, watermark
```

---

## 三、主要角色（`major`）與路人（`minor`）的視覺區分準則

實測確認：單靠「素色門派制服＋正面呆立」會直接淪為守門路人；過度破爛或露肩＋西式皮帶扣則會跑偏成土匪。主要角色定稿時須滿足以下四條：

1. **三七側身動態與視線**：除刻意表現呆板的角色外，避免正臉證件照站姿；採三七側身、回眸或重心偏移（如韓燼跛腳重心偏左），搭配微風揚起的衣擺、飄帶或披風拉出動態剪影。
2. **至少一個「遠看就認得」的焦點結構**：例：顏天衡的青玉冠＋素白玉佩＋飄帶；姜鐵衣的左肩古銅山嶽單肩肩鎧＋開衩長擺武袍＋素白髮帶；韓燼的皮圍裙＋凹葫蘆＋重鎚。
3. **名門正道與草莽邪派的服飾分界**：
   - **名門九宗**：剪裁整齊、有宗門幾何／雲石滾邊暗紋、傳統布質束腰配玉佩或石鐵腰牌，絕不用破爛圍巾與西式金屬皮帶扣。
   - **綠林／草莽**：可採磨損暗紅長巾、粗革皮帶、不對稱破口，與名門拉開視覺陣營感。
4. **武學代價外顯**：將角色卡第 6、10 節的身體與心性代價畫進細節（刀疤、劍繭、古銅膚色、赤足、護臂、玉佩裂紋），留給高江湖閱歷玩家辨識。

### 垂直切片與重點勢力配色基準

| 勢力 | 主色 | 輔色／跳色 | 標誌元素 |
|---|---|---|---|
| 泰山宗（`fac_taishan`） | 月白、淡石青 | 墨灰、素白玉 | 青玉冠、交領唐制儒衫、直劍、白玉佩 |
| 天柱宗（`fac_tianzhu`） | 玄青、原色粗麻 | 古銅金、赭褐 | 山紋滾邊開衩長擺武袍、單肩古銅肩鎧（親傳）、玄鐵護臂、赤足綁腿、石鐵腰牌 |
| 綠林盟（`fac_lulin`） | 暗褐、炭黑 | 舊朱紅、生鐵灰 | 粗革腰封、磨損長巾、厚背重刀或鐵箍棍 |
| 桑梓莊鄭氏（`fac_sangzi`） | 麥褐、深青 | 暖灰、古銅 | 厚實中原士紳常服、玉扣或族紋佩 |
| 狴犴鎮（`fac_zhen_bian`） | 鐵灰、玄黑 | 暗金、朱緋 | 唐制明光甲／公服勁裝、法度森嚴的儀態 |
| 鎮岳司（`fac_zhenyue`） | 玄墨、藏青 | 暗銅、鐵牌 | 制式公服勁裝、鎮岳腰牌、直刃橫刀 |

---

## 四、四段式立繪轉譯工作流

每個角色依角色卡第 10 節（臉部特徵、身材與體態、服飾與隨身物）與第 11 節（表情組、慣用動作、待機姿態）拆成四段：

1. **畫風錨點**：直接貼上第一節共用錨點。
2. **角色本體**：依序寫出「年齡與身分 → 臉部特徵與髮型 → 身材與體態 → 服飾層次與焦點配件 → 兵器與動態站姿」。
3. **負面提示詞**：貼上第二節共用負面詞，視角色補上該角不可出現的特徵（如中年角加 `young face`、有鬚角加 `clean shaven`）。
4. **差分（表情與 `look_` 外觀）**：母圖定稿後，將母圖設為角色參考圖，只替換表情或衣裝段落。

> **實作提醒**：帶入母圖當參考時，模型容易鎖死下半身站姿；因此**母圖一定要先抽到正確的左右重心、手勢與兵器端點**（或先水平鏡像修正），再開始跑表情與換裝差分。

### 範例 A：韓燼（`han-jin`，41 歲・槐里跛腳鐵匠）

- **本體提示詞**：
  ```
  A 41-year-old former frontier swordsman now living as a village blacksmith.
  Tall and broad-shouldered, weathered dark tanned skin from years of frontier wind and sand,
  rough short beard and stubble, tired but sharp eyes that watch everything,
  gray-streaked black hair tied back carelessly with a cloth strip.
  Old healed saber scars on both forearms and across the collarbone, partly hidden under soot.
  Wears a worn leather blacksmith apron over a rough hemp tunic with sleeves rolled up,
  a dented gourd wine flask at his waist, rough cloth boots.
  Lame right leg: weight resting firmly on his left leg, right leg slightly relaxed;
  his right hand grips the cloth-wrapped shaft of a heavy iron forging hammer the way a swordsman grips a saber hilt.
  Northwestern frontier Chinese features, rugged and silent, a man who stopped making promises.
  ```
- **常用差分**：
  - 不耐：`frowning, looking away, impatient`
  - 醉：`flushed cheeks, half-lidded eyes, holding the gourd to his mouth`
  - 殺氣：`cold intense glare, shoulders tense, hammer raised slightly like a blade`
  - 重新佩刀（`look_han_jin_blade`）：拿掉 beard 與 apron，改為 `clean shaven, weathered dark frontier travel cloak over fitted Tang-dynasty dark martial robe, lacquer-peeled long Tang saber at his hip, standing straight with quiet resolve despite the limp`

### 範例 B：顏天衡（`yan-tianheng`，22 歲・泰山宗執禮劍）

- **本體提示詞**：
  ```
  A 22-year-old Chinese Confucian swordsman of the Taishan Sect.
  Lean, sculpted handsome face, eyebrows slightly knit with quiet discipline,
  clear sharp upright eyes, warm fair skin, clean-shaven, slightly tense jawline.
  Jet-black long hair neatly bound in a celadon jade topknot crown with flowing ribbons and fine wisps framing his temples.
  Tall, slender yet leanly athletic build with straight shoulders, subtle sword calluses on his right hand.
  Wears a spotless muted celadon-blue and off-white Tang-dynasty Confucian scholar-warrior robe billowing slightly at the hem,
  layered cross-collar lapels, dark slate sash with a flawless white jade pendant, dark cloth boots.
  Dynamic poised stance, left hand resting on a dark lacquer Chinese straight sword (jian) at his hip with thumb pressed firmly against the bronze guard.
  ```
- **常用差分**：
  - 破執見仁（`look_yan_tianheng_enlightened`）：`relaxed serene brows, faint warm calm smile, slightly travel-dusted plain scholar attire, white jade pendant showing a fine hairline crack`
  - 誅心劍魔（`look_yan_tianheng_zhuxin`）：`pale cold unforgiving face, chilling sharp glare, shattered white jade pendant still hanging at waist, dark bloodstains on the lacquer scabbard`

### 範例 C：姜鐵衣（`jiang-tieyi`，20 歲・天柱宗親傳女弟子）

- **本體提示詞**：
  ```
  An extraordinarily striking and charismatic 20-year-old East Asian female martial heroine, top-ranked prodigy of a prestigious orthodox mountain sect (Tianzhu Sect), NOT a bandit or generic guard.
  Stunning aristocratic-yet-fierce face with sharp sword-like eyebrows, captivating phoenix eyes full of quiet intensity, sculpted nose and jawline, warm sun-bronzed complexion, faint old training scar across her left cheekbone.
  Thick jet-black hair swept into a high dramatic ponytail bound with a carved antique-bronze crown clasp and flowing ivory silk hair ribbons.
  Tall, statuesque, athletic broad-shouldered build with sculpted forearms and commanding barefoot stance.
  Wears an immaculate orthodox Tang-dynasty high-rank martial robe: crisp ivory inner tunic with rolled sleeves, sweeping deep slate-indigo and charcoal split-hem martial longcoat trimmed with antique-gold geometric mountain embroidery, an asymmetric carved antique-bronze single shoulder guard on her left shoulder, wide woven ochre-brown cloth waist sash with a heavy carved stone-and-iron sect token, refined black-iron engraved forearm gauntlets, dark trousers with tidy white linen shin wraps, barefoot.
  Dynamic three-quarter heroic stance with billowing longcoat hem, holding a tall single-headed dark ironwood Chinese spear (antique-bronze rings and flowing ivory-white tassel at the spearhead, plain iron buttcap at the bottom) diagonally beside her.
  ```
- **常用差分**：
  - 焚骨訣代價（`look_jiang_tieyi_fengu`）：`fierce bloodshot glare, flushed heat-steaming skin, cracked iron gauntlets, torn outer sleeve revealing bruised calloused arms, unyielding stance`

---

## 五、各工具用法

| 工具 | 貼法 |
|---|---|
| Midjourney | 畫風錨點＋角色本體，負面提示詞放進 `--no`，比例用 `--ar 2:3` |
| Gemini／ChatGPT | 直接貼「畫風錨點＋角色本體＋負面限制（改寫為 no ...）」並指定比例 `2:3`；定稿後將母圖設為參考做差分 |
| ComfyUI（Flux／SD） | 畫風錨點＋本體放正向，負面提示詞放反向；定稿 15～30 張跨角色立繪後可統一訓練專案風格 LoRA |
