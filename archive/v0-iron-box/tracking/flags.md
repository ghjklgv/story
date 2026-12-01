# 旗標登記表

所有在劇本中讀寫的變數都必須登記在此，避免重名或拼錯。

## 前綴規則

| 前綴 | 意義 | 型別 | 範例 |
|---|---|---|---|
| `flag_` | 事件是否發生 | bool | `flag_ch01_spared_bandit` |
| `aff_` | 角色好感度 | int | `aff_lin_qingyan` |
| `rep_` | 勢力聲望 | int | `rep_shaolin` |
| `stat_` | 主角屬性（俠義、名聲等） | int | `stat_chivalry` |
| `item_` | 關鍵劇情物品持有 | bool | `item_jade_token` |

## 登記表

| 旗標 | 型別 | 預設值 | 寫入位置 | 讀取位置 | 說明 |
|---|---|---|---|---|---|
| `aff_lin_qingyan` | int | 0 | ch00 sc02 | ch00 sc02、sc04 | 林清晏好感 |
| `flag_ch00_asked_lin_origin` | bool | false | ch00 sc02 | ch00 sc04；ch02 | 是否問過林清晏來歷 |
| `flag_ch00_saved_xiaoliu` | bool | false | ch00 sc03 | ch00 sc04 | 放下鐵箱救小六子 |
| `flag_ch00_guarded_box` | bool | false | ch00 sc03 | 待用 | 守箱不救人 |
| `flag_ch00_told_han_truth` | bool | false | ch00 sc04 | ch01 | 是否告訴韓九看見官印 |
| `stat_chivalry` | int | 0 | ch00 sc03 | 結局 | 俠義：重人情、敢破規 |
| `stat_duty` | int | 0 | ch00 sc03 | 結局 | 守責：重承諾、守規矩 |

## 系統呼叫

| 呼叫 | 位置 | 說明 |
|---|---|---|
| `Game.start_battle("ch00_ambush_wave1")` | ch00 sc03 | 教學戰：韓九霄 + 沈硯 vs 黑衣人 ×3 |
| `Game.start_battle("ch00_ambush_wave2")` | ch00 sc03 | 林清晏加入；面具人登場，打到 HP 50% 觸發撤退演出 |
