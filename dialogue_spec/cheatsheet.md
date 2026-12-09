# 寫手速查表

寫事件與劇本只需要這一頁。完整規則見 `design/design-bible.md`，語法見 `format.md`。

## 1. 動筆前先確定五件事

| 項目 | 問自己 |
|---|---|
| 觸發 | 什麼時候、在哪裡、誰主動？ |
| 誘因 | 玩家為什麼想看？（資源、預警、錯過有代價、切身相關、改變看得見、謎題） |
| 不插手 | 主角沒來或錯過，世界會怎樣？ |
| 結果 | 每個選項改變哪些性格、關係、旗標？ |
| 連鎖 | 之後影響哪些角色、勢力、世界狀態？ |

先查 `events/action-templates.md`：這是不是某個通用行動？是就套模板，只寫角色台詞。

## 2. 劇本會用到的變數

| 想判斷 | 用什麼 | 範例 |
|---|---|---|
| 主角怎麼被稱呼 | 性別稱呼變數 | `{{p_polite}}`（兄台／姑娘）、`{{p_hero}}`（少俠／女俠）、`{{p_sibling}}`（哥哥／姊姊） |
| 主角名字 | `{{player_name}}`（全名）、`{{player_given}}`（名）、`{{player_zi}}`（字） | 長輩叫名、平輩叫字；姓固定為鄭 |
| 主角性別造成的不同反應 | `player_gender` | `if player_gender == "female":` |
| 依性格換語氣 | `dominant_trait` | `if dominant_trait == "temper+":` |
| 性格門檻選項 | `trait_` | `- 當場廢他一臂 [if trait_mercy >= 50]` |
| 江湖閱歷門檻 | `stat_jianghu` | `[if stat_jianghu >= 400]` |
| 名聲門檻 | `stat_mingsheng`（1～999） | `[if stat_mingsheng >= 300]` |
| 勢力對主角的評價 | `rep_勢力ID`（-300～300） | `if rep_fac_wutai <= -100:` |
| 主角是否被通緝 | `stat_tongji`（0～5） | `if stat_tongji >= 3:` |
| 基礎數值門檻 | `stat_liliang`、`stat_minjie`、`stat_gengu`、`stat_yizhi`、`stat_wuxing` | `[if stat_liliang >= 300]` |
| 生活技能門檻 | `skill_` | `[if skill_yishu >= 200]`（醫術） |
| 修為境界 | `stat_jingjie`（1～20） | `if stat_jingjie >= 13:`（宗師境以上） |
| 江湖榜名次 | `rank_tian`、`rank_qianlong`、`rank_qifeng`（0 為未上榜；外貌二榜不收主角） | `if rank_tian > 0 and rank_tian <= 10:`（天榜前十） |
| 武學程度 | `ma_xxx_level`（0 未學～4 心隨意轉） | `if ma_xxx_level >= 2:` |
| NPC 對主角的態度 | `aff_`（好感）、`res_`（敬重）、`lov_`（情意）、`en_`（恩：他欠主角）、`zhai_`（債：主角欠他）、`chou_`（仇） | `if chou_xxx >= 50:` |
| NPC 記得的事 | `mem_` | `if mem_xxx_saved_sister:` |
| NPC 有沒有看見主角的外觀特徵 | `Game.sees()` | `if Game.sees("npc_guard", "black_nails") == "plain":` |
| 主角在不在某地 | `Game.at()` | `if Game.at("loc_huaili_ferry"):` |
| 現在是什麼時辰 | `time_shichen` | `if time_shichen in ["子", "丑"]:`（深夜） |
| 讓時間流逝 | `Game.advance_time()` | `do Game.advance_time("shichen", 2)` |
| 事件做過沒 | `flag_` | `flag_ev_home_001_done` |
| 某人知不知道某件事 | `Game.knows()` | `if Game.knows("shi-tou", "info_xxx") == "truth":` |
| 讓某人得知某件事 | `Game.learn()` | `do Game.learn("player", "info_xxx", "rumor")` |
| 世界狀態 | `ws_` | `ws_xxx_alive` |
| 成就 | `ach_` | `ach_xxx` |

性格軸的方向：負值是仁、正、靜、守、情；正值是狠、詭、烈、狂、冷。

變數裡的角色 ID 把連字號換成底線：`aff_shi_tou`、`mem_han_jin_kept_secret`；說話者仍寫 `shi-tou:`。

## 3. 程式算，劇本不算

下列由程式計算，劇本只讀、不寫、不自己算：

| 項目 | 說明 |
|---|---|
| `dominant_trait` | 最突出的性格軸 |
| `stat_gengu`、`stat_neili_max` | 總根骨、內力上限 |
| `stat_xiuwei`、`stat_jingjie` | 修為、境界 |
| `rank_` | 江湖榜名次 |
| `ma_xxx_level` | 由層數換算的熟練等級 |
| `Game.sees()` | 外觀是否被看見、是否被識破 |
| 威力、勝負 | 戰鬥系統處理 |
| 走火入魔、頓悟結果、暴露值累積 | 系統處理；劇本只寫演出 |

## 4. 常用數字

| 項目 | 數值 |
|---|---|
| 性格門檻（預設） | ±40 |
| 關係軸 | 好感、敬重 -100～100；情意、恩、債、仇 0～100 |
| 基礎數值 | 力量、敏捷、根骨 1～999；意志、悟性 1～100 |
| 生活技能 | 各 1～999，`skill_` 前綴 |
| 江湖閱歷 | 0～999：0～199 初出茅廬、200～399 略有見識、400～599 老江湖、600～799 見多識廣、800～999 洞若觀火 |
| 境界 | 凡俗 1～4、入流 5～8、成名 9～12、宗師 13～16、天人 17～20 |
| 熟練等級 | 入門（1～3 層）、精通（4～6）、圓滿（7～9）、心隨意轉（九層之上） |
| 品級 | 黃、玄、地、天，各分下中上；品級值 1～12 |

## 5. 寫作重點

| 規則 | 說明 |
|---|---|
| 短 | 表層 3 分鐘內讀完 |
| 然後呢 | 讀完必須帶來可行動的東西 |
| 說人話 | NPC 只講自己在乎的事，不解說世界觀 |
| 語氣版本 | 關鍵對話 2～4 種性格語氣，必有 `else` 預設版 |
| 不寫死 | 主角稱呼一律用變數；模板內不寫特定角色 |
| 登記 | 新變數登記到 `tracking/flags.md`，新名詞登記到 `bible/glossary.md` |
| 禁用 | 「嘴角微微上揚」「眼中閃過一絲」這類 AI 慣用描寫 |
