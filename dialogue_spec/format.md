# 劇本格式規格

正文採 Godot [Dialogue Manager](https://github.com/nathanhoad/godot_dialogue_manager) 的 `.dialogue` 語法，可直接被遊戲讀取。

## 1. 基本語法

| 元素 | 寫法 | 說明 |
|---|---|---|
| 標題（段落） | `~ title` | 可被跳轉 |
| 台詞 | `角色ID: 台詞` | 角色 ID 須與角色卡 slug 相同；主角用 `player`；泛用 NPC 用 `npc_` 前綴，須登記於 `characters/_generic-npcs.md` |
| 旁白 | `narrator: ...` | |
| 選項 | `- 選項文字` | 子內容用 Tab 縮排 |
| 條件選項 | `- 選項文字 [if 條件]` | 不符條件的選項不顯示 |
| 跳轉 | `=> title`、`=> END` | |
| 條件 | `if 條件:`／`elif`／`else:` | |
| 設定變數 | `set 變數 = 值`、`set 變數 += 值` | 變數須登記於 `tracking/flags.md` |
| 呼叫系統 | `do Game.xxx(...)` | 戰鬥、時間推進、事件排程等 |

主角姓鄭，名與字由玩家自訂，台詞中一律用變數：

| 變數 | 內容 | 用途 |
|---|---|---|
| `{{player_name}}` | 全名，例：鄭某某 | 正式場合、旁白 |
| `{{player_given}}` | 名 | 長輩、家人直呼 |
| `{{player_zi}}` | 字 | 平輩、朋友相稱 |

江湖上稱呼主角時，姓直接寫「鄭」，例如「鄭{{p_hero}}」。

小妹也姓鄭，名字可由玩家自訂，用 `{{sister_name}}`。

### 1.1 主角性別

主角男女皆可。涉及主角的稱呼一律使用下列變數，不得寫死：

| 變數 | 男 | 女 | 用途 |
|---|---|---|---|
| `player_gender` | `"male"` | `"female"` | 條件判斷 |
| `{{p_he}}` | 他 | 她 | 第三人稱 |
| `{{p_polite}}` | 兄台 | 姑娘 | 平輩客氣稱呼 |
| `{{p_hero}}` | 少俠 | 女俠 | 江湖稱呼 |
| `{{p_young}}` | 公子 | 小姐 | 對有身家者的稱呼 |
| `{{p_sibling}}` | 哥哥 | 姊姊 | 小妹對主角的稱呼 |

稱呼以外，NPC 若因主角性別而有不同反應，用條件分支：

```
if player_gender == "female":
	xxx: 女子也想拜入本門？
else:
	xxx: 想拜入本門？
```

新增稱呼變數須先在本表登記。

## 2. 變數前綴

| 前綴 | 意義 | 型別 | 範例 |
|---|---|---|---|
| `trait_` | 性格軸（主角） | int -100～100 | `trait_mercy` |
| `aff_` | 好感 | int -100～100 | `aff_xxx` |
| `res_` | 敬重 | int -100～100 | `res_xxx` |
| `en_` | 恩：他欠主角的恩情 | int 0～100 | `en_xxx` |
| `zhai_` | 債：主角欠他的恩情 | int 0～100 | `zhai_xxx` |
| `chou_` | 仇：他對主角的仇恨 | int 0～100 | `chou_xxx` |
| `lov_` | 情意 | int 0～100 | `lov_xxx` |
| `mem_` | 角色記得的具體事件 | bool | `mem_xxx_spared_brother` |
| `flag_` | 事件是否發生 | bool | `flag_ev_home_001_done` |
| `ach_` | 成就是否達成 | bool | `ach_xxx` |
| `fac_` | 勢力狀態：武力、財力、人望 1～999；地盤、立場、存亡 | int／enum／bool | `fac_wutai_wuli`、`fac_wutai_stance` |
| `rel_` | 勢力之間的關係 | int -300～300 | `rel_fac_wutai_fac_taishan` |
| `rep_` | 勢力對主角的聲望 | int -300～300 | `rep_fac_wutai` |
| `ws_` | 世界狀態 | bool／enum | `ws_xxx_alive` |
| `ma_` | 武學層數與熟練等級 | 層數 `ma_xxx_layer`：int 0～總層數+1（總層數+1 為心隨意轉）；等級 `ma_xxx_level`：int 0～4（0 未學、1 入門、2 精通、3 圓滿、4 心隨意轉），由程式依層數計算，只讀 | `ma_xxx_layer`、`ma_xxx_level` |
| `skill_` | 生活技能 | int 1～999 | `skill_liandan`（煉丹） |
| `money` | 錢，以文計 | int | `money` |
| `home_` | 家業 | int | `home_land` |
| `stat_` | 數值（非性格） | int | 基礎數值 `stat_liliang`、`stat_minjie`、`stat_gengu_xian`、`stat_gengu_hou`、`stat_yizhi`、`stat_wuxing`；江湖閱歷 `stat_jianghu`（0～999）；名聲 `stat_mingsheng`（1～999）；內力 `stat_neili_yang`、`stat_neili_yin`、`stat_neili_he`。總根骨 `stat_gengu`、內力上限 `stat_neili_max`、修為 `stat_xiuwei`、境界 `stat_jingjie`（1～20）由程式計算，只讀不寫 |
| `look_` | 外觀特徵 | bool／enum | `look_player_black_nails` |
| `hide_` | 遮掩部位（hands／face／eyes／hair／body／aura） | bool | `hide_player_hands` |
| `exp_` | 兼修暴露值 | int 0～100 | `exp_ma_xxx` |
| `src_` | 武學取得來源 | enum：`sect`／`master`／`clan`／`self`／`manual_partial`／`manual_wrong`／`manual_fake`／`manual_trap`／`manual_hidden`／`stolen` | `src_ma_xxx` |

NPC 自身的性格軸與數值寫作 `trait_角色ID_軸`、`stat_角色ID_項目`，例如 `trait_xxx_mercy`、`stat_xxx_jianghu`。

角色 ID（角色卡 slug）含連字號，用在變數名稱裡時一律把連字號換成底線：角色 `shi-tou` 的好感寫作 `aff_shi_tou`，記憶寫作 `mem_shi_tou_xxx`。台詞的說話者仍用原本的角色 ID（`shi-tou:`）。

`dominant_trait` 由程式計算，見第 3 節。

## 3. 性格語氣版本

同一句意思，依主角性格給不同台詞，最多四版，必須有 `else` 預設版。

多條軸同時達門檻時，以絕對值最大的軸為準。程式在每段對話前計算 `dominant_trait`，值為軸名加方向，例如 `"temper+"`（烈）、`"mercy-"`（仁）；沒有任何軸達門檻（預設 ±40）時為 `"none"`。依性格分語氣時一律用它，不要自己串多個 `trait_` 判斷：

```
- 回應他的挑釁
	if dominant_trait == "temper+":
		player: [expr=angry]再說一遍？
	elif dominant_trait == "guile+":
		player: [expr=smile]說得是。（他的名字，我記下了。）
	elif dominant_trait == "mercy-":
		player: [expr=neutral]言重了。
	else:
		player: 這話，不太好聽。
```

條件選項（性格門檻）：

```
- 當場廢他一臂 [if trait_mercy >= 50]
	set trait_mercy += 5
- 笑著賠禮，暗中記下他的名字 [if trait_guile >= 40]
	set trait_guile += 3
- 一笑置之
	set trait_temper -= 2
```

## 4. 引用角色記憶

NPC 提到主角過去的具體行為時，用 `mem_` 旗標分支：

```
if mem_xxx_saved_sister:
	xxx: 三年前在渡口，你救過我妹妹。這份情我記著。
elif chou_xxx >= 50:
	xxx: 你還敢來？
else:
	xxx: 閣下是？
```

## 5. NPC 轉變後的說話方式

角色轉變後的台詞依其狀態旗標分支，台詞須符合角色卡「說話風格」對應版本：

```
if ws_xxx_changed:
	xxx: [expr=neutral]……謝了。
else:
	xxx: [expr=cold]不用你多事。
```

## 6. NPC 依外觀反應

外觀是否被看見由程式依規則判定（設計總綱 2.5、6.5）：特徵所在部位未遮掩即可見；已遮掩時，觀察者江湖閱歷 ≥ 遮掩難度即識破。劇本一律用 `Game.sees()` 取得結果，不自行計算：

```
if Game.sees("npc_guard", "black_nails") == "plain":
	npc_guard: [expr=angry]毒門的人？滾出城去！
elif Game.sees("npc_guard", "black_nails") == "seen_through":
	npc_guard: ……手套底下藏的什麼？把手伸出來。
else:
	npc_guard: 進城繳兩文錢。
```

| 回傳值 | 意義 |
|---|---|
| `"plain"` | 未遮掩，直接看見 |
| `"seen_through"` | 已遮掩，但被識破 |
| `"hidden"` | 沒有看見 |

## 7. 演出指令標籤

寫在台詞中，由遊戲程式解析觸發。

| 標籤 | 用途 | 範例 |
|---|---|---|
| `[expr=名稱]` | 切換表情 | `[expr=angry]` |
| `[anim=名稱]` | 播放動作 | `[anim=cross_arms]` |
| `[enter=位置]`／`[exit]` | 進出場 | `[enter=left]` |
| `[sfx=名稱]` | 音效 | `[sfx=sword_draw]` |
| `[bgm=名稱]` | 背景音樂 | `[bgm=tension_01]` |
| `[shake]` | 畫面震動 | |
| `[wait=秒數]` | 停頓 | `[wait=0.5]` |
| `[look=名稱]` | 切換外觀狀態（Shader、疊加、部件） | `[look=eyes_red]`、`[look=aura_frost]` |

表情與動作名稱須先在角色卡「立繪與演出」登記。

## 8. 系統呼叫

| 呼叫 | 用途 |
|---|---|
| `do Game.start_battle("戰鬥ID")` | 進入戰鬥 |
| `do Game.advance_time("單位", 數量)` | 推進遊戲時間；單位為 `"ke"`（刻）、`"shichen"`（時辰）、`"day"`、`"month"` |
| `do Game.schedule_event("事件ID", "時間")` | 排程後續事件（連鎖） |
| `do Game.spread_rumor("傳聞ID")` | 散布傳聞 |
| `do Game.send_letter("書信ID", "延遲")` | 寄送家書或書信 |
| `do Game.record("江湖錄條目ID")` | 寫入江湖錄 |
| `Game.knows("角色ID", "消息ID")` | 某角色知道某消息到什麼程度：`"none"`／`"rumor"`／`"truth"`；角色ID 填 `player` 為主角（設計總綱 2.8） |
| `do Game.learn("角色ID", "消息ID", "版本")` | 讓某角色得知某消息，版本為 `"rumor"` 或 `"truth"`；主角得知時同步更新人物簿與風聲頁 |
| `do Game.trigger_insight("頓悟ID")` | 進入頓悟演出 |
| `do Game.achieve("成就ID")` | 達成成就；白銀成就會詢問玩家是否結束遊戲 |
| `do Game.npc_line(角色ID, "欄位")` | 通用行動模板中取用角色台詞（角色卡第 12 節）；無則用模板通用台詞 |
| `Game.sees("觀察者ID", "外觀特徵")` | 判定觀察者是否看見主角某外觀特徵，回傳值見第 6 節 |
| `Game.battle_result()` | 上一場戰鬥的結果：`"win"`／`"lose"`／`"draw"` |
| `Game.sect_exam("宗門ID")` | 宗門考核判定，回傳 `"pass"`／`"fail"`；先按宗門收徒資格判定（五台限男性），再依勢力條目考核 |
| `do Game.assign_gifted_sect()` | 天賦出眾時，先依收徒資格篩選宗門（五台限男性），再依主角數值指定上門的宗門，寫入 `player_gifted_sect` |
| `do Game.adjust_home("項目", 百分比)` | 依百分比增減家業（`granary` 存糧、`land` 田畝等）；家中細節不顯示給玩家 |
| `do Game.learn_martial("武學ID", 層數)` | 學得武學到指定層數，並記錄取得來源 |
| `do Game.request_leave("宗門ID")`、`Game.leave_granted()` | 向宗門請假下山，及是否獲准 |
| `do Game.make_promise("承諾ID", "期限")` | 登記主角許下的承諾（設計總綱 6.9）；期限可留空 |
| `do Game.keep_promise("承諾ID")`、`do Game.break_promise("承諾ID")` | 兌現或背棄承諾；逾期由系統自動判定失信 |
| `Game.recent_broken()` | 30 天內的失信次數 |
| `do Game.give_item("物品ID", 數量)` | 給予主角物品 |
| `do Game.choose_sect_for_route()` | 開啟選擇宗門的介面，只列符合收徒資格的宗門（五台限男性），結果寫入 `player_route_target` |
| `do Game.start_route("路線")` | 序章結束，進入成年後的路線 |
| `do Game.resolve_prologue("選擇")` | 序章終局結算：依序章累積狀態與終局選擇，決定家人遭遇與槐里狀態 |
| `Game.at("地點ID")` | 主角此刻是否在某地點（含所在時辰），回傳 bool；用於「人要在場才發生」的事件 |
| `do Game.prologue_review()` | 序章結尾回顧「你成了什麼樣的人」，並使悟性、先天根骨定型（設計總綱 0.3；`bible/prologue.md` 第 5 節） |

新增系統呼叫須先在本表登記。

## 9. 檔案開頭

```
# event: ev_home_001
# location: loc_xxx
# characters: player, xxx
# purpose: 本事件戲劇目的
# status: L2
```
