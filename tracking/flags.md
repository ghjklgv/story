# 旗標登記表

所有在劇本中讀寫的變數都必須登記，避免重名或拼錯。前綴規則見 `dialogue_spec/format.md` 第 2 節。

## 主角性格軸

| 變數 | 左端（-） | 右端（+） | 初始值 |
|---|---|---|---|
| `trait_mercy` | 仁 | 狠 | 0 |
| `trait_guile` | 正 | 詭 | 0 |
| `trait_temper` | 靜 | 烈 | 0 |
| `trait_order` | 守 | 狂 | 0 |
| `trait_heart` | 情 | 冷 | 0 |

## 主角基本與數值

| 變數 | 型別 | 範圍／值 | 初始值 | 說明 |
|---|---|---|---|---|
| `player_gender` | enum | `"male"`／`"female"` | 開局選擇 | 主角性別 |
| `player_given` | string | — | 開局自訂 | 主角的名；姓固定為鄭 |
| `player_zi` | string | — | 開局自訂 | 主角的字 |
| `sister_name` | string | — | 開局自訂 | 小妹的名（姓鄭） |
| `stat_mingsheng` | int | 1～999 | 1 | 名聲 |
| `money` | int | 0～ | 待定 | 錢，以文計 |
| `home_land` | int | 0～ | 待定 | 家中田畝 |
| `home_tenants` | int | 0～ | 待定 | 佃戶數 |
| `home_granary` | int | 0～ | 待定 | 存糧 |
| `stat_tongji` | int | 0～5 | 0 | 通緝階段：1 記名、2 緝拿、3 海捕、4 天下通緝、5 正道追殺 |
| `stat_age` | int | 8～ | 8 | 年齡，由元年推算，只讀 |
| `stat_qixue` | int | 0～上限 | 上限 | 氣血；上限依根骨、力量由程式計算 |
| `stat_shangshi` | int | 0～3 | 0 | 傷勢：0 無傷、1 輕傷、2 重傷、3 垂危 |
| `stat_shouyuan` | int | — | 約 60 | 壽元 |
| `rep_勢力ID` | int | -300～300 | 0 | 各勢力對主角的聲望 |
| `stat_jianghu` | int | 0～999 | 0（序章中可能調整） | 江湖閱歷 |
| `stat_liliang` | int | 1～999 | 開局擲骰＋問答＋喜好 | 力量 |
| `stat_minjie` | int | 1～999 | 開局擲骰＋問答＋喜好 | 敏捷 |
| `stat_gengu_xian` | int | 1～999 | 開局擲骰＋問答＋喜好 | 先天根骨 |
| `stat_gengu_hou` | int | 0～上限 | 0 | 後天根骨，上限由先天根骨決定 |
| `stat_gengu` | int | — | 程式計算 | 總根骨（先天＋後天），只讀 |
| `stat_yizhi` | int | 1～100 | 開局擲骰＋問答＋喜好 | 意志 |
| `stat_wuxing` | int | 1～100 | 開局擲骰＋問答＋喜好 | 悟性（天生） |
| `stat_neili_yang` | int | 0～上限 | 0 | 陽剛內力 |
| `stat_neili_yin` | int | 0～上限 | 0 | 陰柔內力 |
| `stat_neili_he` | int | 0～上限 | 0 | 陰陽融合內力 |
| `stat_neili_max` | int | — | 程式計算 | 內力上限，依根骨，只讀 |
| `stat_xiuwei` | int | — | 程式計算 | 修為，只讀 |
| `stat_jingjie` | int | 1～20 | 程式計算 | 境界：五大境二十階，只讀 |
| `skill_liandan` | int | 1～999 | 依序章 | 煉丹 |
| `skill_duanzao` | int | 1～999 | 依序章 | 鍛造 |
| `skill_yishu` | int | 1～999 | 依序章 | 醫術 |
| `skill_caiji` | int | 1～999 | 依序章 | 採集 |
| `skill_jianding` | int | 1～999 | 依序章 | 鑑定 |
| `skill_jingshang` | int | 1～999 | 依序章 | 經商 |
| `skill_nongshi` | int | 1～999 | 依序章 | 農事 |
| `skill_wenmo` | int | 1～999 | 依序章 | 文墨 |
| `skill_yinlv` | int | 1～999 | 依序章 | 音律 |
| `skill_yirong` | int | 1～999 | 依序章 | 易容 |
| `skill_miaoshou` | int | 1～999 | 依序章 | 妙手 |
| `skill_qishu` | int | 1～999 | 依序章 | 騎術 |
| `skill_shuixing` | int | 1～999 | 依序章 | 水性 |
| `skill_pengren` | int | 1～999 | 依序章 | 烹飪 |
| `dominant_trait` | enum | `"軸名+"`／`"軸名-"`／`"none"` | 程式計算 | 最突出的性格軸 |

## 登記表

| 變數 | 型別 | 預設值 | 寫入事件 | 讀取事件 | 說明 |
|---|---|---|---|---|---|
| | | | | | |

## 系統呼叫 ID

| ID | 類型 | 使用事件 | 說明 |
|---|---|---|---|
| | 戰鬥／傳聞／書信／江湖錄／頓悟 | | |
