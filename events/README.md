# 事件

開放江湖以「事件」為劇本單位，不使用章節。一個事件 = 一個可被觸發的情境，含觸發條件、選擇、結果與連鎖。

## 目錄

| 目錄 | 事件類型 | ID 前綴 |
|---|---|---|
| `home/` | 序章與家族事件 | `ev_home_` |
| `world/` | 世界時間線上的干涉點 | `ev_world_` |
| `character/` | 角色主動事件、命運線、轉變事件 | `ev_character_` |
| `sect/` | 宗門路線事件（九宗、十派） | `ev_sect_` |
| `clan/` | 世家路線事件（十門） | `ev_clan_` |
| `retainer/` | 門客路線事件（九鎮） | `ev_retainer_` |
| `office/` | 官府路線事件（鎮岳司） | `ev_office_` |
| `hidden/` | 隱世路線事件（驚雷谷、玄冰淵） | `ev_hidden_` |
| `demon/` | 魔道路線事件（十萬大山） | `ev_demon_` |
| `roam/` | 江湖遊蕩事件 | `ev_roam_` |
| `insight/` | 頓悟事件與契機 | `ev_insight_` |
| `rumor/` | 傳聞、書信、見聞碎片 | `rum_`、`ltr_`、`note_` |
| `action/` | 通用行動模板（見 `action-templates.md`） | `act_` |
| `faction/` | 通用勢力互動模板（見 `faction-templates.md`） | `fx_` |

## 流程

1. 用 `_template.md` 寫事件檔（觸發、選擇、結果、連鎖）
2. 事件到 L2 後，對話寫在 `script/` 對應路徑的 `.dialogue` 檔
3. 事件影響的旗標登記於 `tracking/flags.md`
