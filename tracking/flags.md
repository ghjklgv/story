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
| `home_renwang` | int | 0～ | 待定 | 鄉里人望：主角家在槐里的人望 |
| `stat_tongji` | int | 0～5 | 0 | 通緝階段：1 記名、2 緝拿、3 海捕、4 天下通緝、5 正道追殺 |
| `stat_age` | int | 8～ | 8 | 年齡，由元年推算，只讀 |
| `stat_qixue` | int | 0～上限 | 上限 | 氣血；上限依根骨、力量由程式計算 |
| `stat_shangshi` | int | 0～3 | 0 | 傷勢：0 無傷、1 輕傷、2 重傷、3 垂危 |
| `stat_shouyuan` | int | — | 約 60 | 壽元 |
| `stat_pilao` | int | 0～100 | 0 | 疲勞；由系統依行動與休息增減 |
| `time_shichen` | enum | 子～亥 | 依開局 | 現在時辰，只讀 |
| `rep_勢力ID` | int | -300～300 | 0 | 各勢力對主角的聲望 |
| `stat_jianghu` | int | 0～999 | 0（序章中可能調整） | 江湖閱歷 |
| `stat_liliang` | int | 1～999 | 開局擲骰＋問答＋喜好 | 力量 |
| `stat_minjie` | int | 1～999 | 開局擲骰＋問答＋喜好 | 敏捷 |
| `stat_gengu_xian` | int | 1～999 | 開局小幅隨機＋問答＋喜好；序章成形 | 先天根骨，16 歲定型 |
| `stat_gengu_hou` | int | 0～上限 | 0 | 後天根骨，上限由先天根骨決定 |
| `stat_gengu` | int | — | 程式計算 | 總根骨（先天＋後天），只讀 |
| `stat_yizhi` | int | 1～100 | 開局擲骰＋問答＋喜好 | 意志 |
| `stat_wuxing` | int | 1～100 | 開局小幅隨機＋問答＋喜好；序章成形 | 悟性，16 歲定型 |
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
| `rank_tian` | int | 0～100 | 程式計算 | 天榜名次，0 為未上榜，只讀 |
| `rank_qianlong` | int | 0～50 | 程式計算 | 潛龍榜名次（男主角，30 歲以下），只讀 |
| `rank_qifeng` | int | 0～50 | 程式計算 | 棲鳳榜名次（女主角，30 歲以下），只讀 |
| `dominant_trait` | enum | `"軸名+"`／`"軸名-"`／`"none"` | 程式計算 | 最突出的性格軸 |

## 登記表

| 變數 | 型別 | 預設值 | 寫入事件 | 讀取事件 | 說明 |
|---|---|---|---|---|---|
| `flag_ev_home_001_done` | bool | false | ev_home_001 | 多數序章事件 | 開蒙完成 |
| `player_token` | enum | none | ev_sect_001、ev_sect_002 | ev_sect_002 | 令牌：宗門 ID／none／expired |
| `player_sect` | enum | none | ev_sect_001、ev_sect_002 | ev_home_002、ev_world_004 | 主角所屬宗門 ID／none |
| `flag_shitou_tested` | bool | false | ev_sect_001 | ev_character_005 | 石頭在擇徒時被看見天賦 |
| `flag_ev_sect_002_left` | bool | false | ev_sect_002 | — | 持令牌離家 |
| `flag_rum_001_heard` | bool | false | rum_001 | — | 聽過論劍傳聞 |
| `ws_shitou_fight` | enum | none | ev_character_001 | ev_character_005 | 了結一架：win／lose／draw／refuse／trick |
| `mem_shi_tou_dung_fight` | bool | false | ev_character_001、小任務 | 石頭成年重逢 | 被石頭砸一身大便 |
| `home_granary_choice` | enum | default | ev_world_001 | ev_world_002、ev_character_005 | 旱年開倉：open／keep／secret／default |
| `flag_met_gaibang` | bool | false | ev_world_002 | 成年後丐幫事件 | 結識丐幫 |
| `flag_drove_refugees` | bool | false | ev_world_002 | — | 驅趕流民 |
| `flag_called_wei` | bool | false | ev_world_002 | — | 請縣尉維持秩序 |
| `flag_gaibang_tour` | bool | false | ev_world_002 | — | 跟丐幫弟子見識市井 |
| `flag_asked_han` | bool | false | ev_character_002 | — | 追問老韓身分 |
| `mem_han_jin_kept_secret` | bool | false | ev_character_002 | ev_character_003 | 替老韓保密 |
| `flag_told_on_han` | bool | false | ev_character_002 | ev_character_003、ev_character_004 | 告發老韓 |
| `flag_begged_han` | bool | false | ev_character_002 | — | 求老韓教武 |
| `flag_broke_promise` | bool | false | 序章各事件 | ev_character_003 | 序章中曾失信（例如答應小妹的事沒做到） |
| `flag_han_teaches` | bool | false | ev_character_003 | ev_character_004、成年後 | 老韓傳授祁連刀法 |
| `flag_asked_han_promise` | bool | false | ev_character_003 | ev_character_004 | 問過老韓為何不許諾 |
| `flag_refused_han` | bool | false | ev_character_003 | — | 拒絕老韓傳功 |
| `flag_rum_002_heard` | bool | false | rum_002 | — | 聽過祁連犯禁傳聞 |
| `flag_saw_han_portrait` | bool | false | rum_002 | ev_character_004 | 注意到海捕畫像像老韓 |
| `ws_han_fate` | enum | none | ev_character_004、序章結算 | ev_world_004、ev_home_003 | 韓燼去向：fled／defended／taken；序章結算後 survived／died |
| `flag_learned_shahe` | bool | false | ev_character_004 | rum_003、成年後 | 得知沙河堡完整經過 |
| `flag_saw_wood_pin` | bool | false | ev_world_003 | — | 注意到母親的木簪 |
| `flag_learned_tax` | bool | false | ev_world_003 | — | 查出縣尉多收山陵錢 |
| `look_zhou_shi_wood_pin` | bool | false | ev_world_003 | — | 母親銀簪換木簪 |
| `home_clan_land` | enum | none | ev_home_002 | ev_character_005、ev_world_004 | 族田：kept／half／lost／lost_hostile |
| `mem_shi_tou_helped_family` | bool | false | ev_character_005 | 石頭成年重逢 | 第 7 年冬送米到石家 |
| `flag_chased_shitou` | bool | false | ev_character_005 | — | 追石頭 |
| `flag_hired_shi_family` | bool | false | ev_character_005 | — | 收留石家當長工 |
| `flag_rum_003_heard` | bool | false | rum_003 | — | 聽過拓跋烈傳聞 |
| `flag_prepared_home` | bool | false | rum_003 | ev_world_004 | 勸家人預作準備 |
| `flag_held_gate` | bool | false | ev_world_004 | 成年後 | 與韓燼守鎮口 |
| `flag_escorted_family` | bool | false | ev_world_004 | 成年後 | 護家人南逃 |
| `flag_saved_deeds` | bool | false | ev_world_004 | 成年後 | 搶出地契族譜 |
| `flag_saved_children` | bool | false | ev_world_004 | 成年後 | 帶鄉里孩子躲進後山 |
| `player_gifted_sect` | enum | none | ev_sect_001 | ev_sect_001 | 天賦出眾時上門的宗門 ID |
| `ws_shitou_sect` | enum | none | ev_sect_001 | ev_character_005 | 主角推薦石頭去的宗門：fac_taishan／fac_heming |
| `ws_shitou_path` | enum | none | ev_character_005 | 成年重逢 | 石頭的去處：fac_lulin／fac_yuyi／fac_taishan／fac_heming／fac_yeyu |
| `flag_shahe_army_clue` | bool | false | rum_003 | 成年後 | 老兵說出拓跋烈的兵扮馬賊的線索 |
| `flag_rushed_home` | bool | false | ev_world_004 | ev_world_004 | 在宗門的主角第 8 年趕回槐里 |
| `flag_left_sect_unauthorized` | bool | false | ev_world_004 | 成年後宗門事件 | 私自下山 |
| `ws_family_fate` | enum | none | 序章結算 | ev_home_003、成年後 | 家人遭遇：safe／homeless／father_wounded／father_dead |
| `ws_shahe_proof` | enum | none | 序章柴房線、烽火 | 成年後睚眥鎮、鎮岳司、韓燼線 | 沙河堡軍令與假家書的去處：none／han_jin／court／yazi／public／kept／burned／lost（`bible/prologue.md` 3.2） |
| `ws_huaili_state` | enum | none | 序章結算 | 成年後 | 槐里狀態：held／ruined／occupied |
| `ws_sister_path` | enum | with_family | 序章結算 | 成年後 | 小妹去處：with_family／baicao |
| `flag_ev_home_003_done` | bool | false | ev_home_003 | — | 成年決定去向 |
| `player_route` | enum | none | ev_home_003 | 成年後 | 成年時選的路線：sect／school／clan_return／retainer／office／roam |
| `player_route_target` | enum | none | ev_home_003 | 成年後 | 路線目標勢力 ID |
| `flag_revenge_lulin` | bool | false | ev_home_003 | 成年後 | 父親死於綠林之手，主角記下此仇 |
| `flag_ev_sect_001_done` | bool | false | ev_sect_001 | — | 事件完成 |
| `flag_ev_character_001_done` | bool | false | ev_character_001 | — | 事件完成 |
| `flag_ev_world_001_done` | bool | false | ev_world_001 | — | 事件完成 |
| `flag_ev_world_002_done` | bool | false | ev_world_002 | — | 事件完成 |
| `flag_ev_character_002_done` | bool | false | ev_character_002 | — | 事件完成 |
| `flag_ev_character_003_done` | bool | false | ev_character_003 | — | 事件完成 |
| `flag_ev_character_004_done` | bool | false | ev_character_004 | — | 事件完成 |
| `flag_ev_world_003_done` | bool | false | ev_world_003 | — | 事件完成 |
| `flag_ev_home_002_done` | bool | false | ev_home_002 | — | 事件完成 |
| `flag_ev_character_005_done` | bool | false | ev_character_005 | — | 事件完成 |
| `flag_ev_world_004_done` | bool | false | ev_world_004 | — | 事件完成 |

| `flag_home_visit` | bool | false | 系統：宗門弟子獲准下山（`Game.request_leave`、`Game.leave_granted`）並人在槐里期間為 true，離開槐里即為 false | ev_home_002 | 主角正在回鄉探親；序章在宗門時，家中事件依此決定親歷或改為家書 |
| `flag_gifted_pending` | bool | false | ev_sect_001 | ev_sect_001 | 天賦出眾、等宗門高層上門 |
| `flag_got_pingan` | bool | false | ev_sect_001、ev_sect_002、ev_home_003 | ev_home_003 | 已收到小妹的平安符，避免重複給予 |
| `aff_zheng_shouzhuo` | int | 見角色卡 | ev_home_001、ev_home_002、ev_sect_001、ev_world_001、ev_world_004、rum_003 | 成年後 | 父親對主角的好感 |
| `aff_zhou_shi` | int | 見角色卡 | ev_sect_001、ev_world_001、ev_world_003、ev_world_004 | 成年後 | 母親對主角的好感 |
| `aff_zheng_he` | int | 見角色卡 | ev_sect_002、ev_world_004 | 成年後 | 小妹對主角的好感 |
| `aff_han_jin` | int | 見角色卡 | ev_character_002、ev_character_003 | ev_character_002 | 韓燼對主角的好感 |
| `res_han_jin` | int | 見角色卡 | ev_character_002、ev_character_003、ev_world_004 | ev_character_003 | 韓燼對主角的敬重 |
| `en_han_jin` | int | 0 | ev_character_004 | 成年後 | 韓燼欠主角的恩 |
| `aff_shi_tou` | int | 見角色卡 | ev_character_001、ev_character_005、ev_sect_001、ev_world_001 | ev_character_005 | 石頭對主角的好感 |
| `res_shi_tou` | int | 見角色卡 | ev_character_001 | 成年後 | 石頭對主角的敬重 |
| `chou_shi_tou` | int | 0 | ev_character_001 | ev_character_005 | 石頭對主角的仇 |
| `en_shi_tou` | int | 0 | ev_character_005、ev_world_001 | 成年後 | 石頭欠主角的恩 |

| `flag_told_helan_han` | bool | false | ev_home_001 | ev_home_004 | 開蒙傍晚告訴胡人鐵匠鋪在哪 |
| `flag_helan_medicine` | bool | false | ev_home_004 | ev_home_004 | 替賀蘭朔買了金瘡藥 |
| `flag_helan_told_more` | bool | false | ev_home_004 | 成年後 | 賀蘭朔說出沙河堡 |
| `flag_oilcloth_at_home` | bool | false | ev_home_004、ev_character_008 | ev_character_008 | 油布包留在家裡未被主角拿到（在宗門或沒去翻） |
| `flag_proof_half` | bool | false | ev_home_004、ev_world_006 | ev_character_008、ev_character_014、ev_world_004、ev_world_006 | 持有半張軍令 |
| `flag_proof_full` | bool | false | ev_world_006 | ev_world_004 | 持有完整軍令與假家書 |
| `flag_kept_fake_letter` | bool | false | ev_world_006 | ev_world_004 | 荒廟交出軍令，但晏更夫留下假家書 |
| `flag_han_knows_shahe` | bool | false | ev_character_008 | ev_world_006 | 韓燼得知屠沙河堡的是拓跋烈 |
| `flag_han_saw_letter` | bool | false | ev_world_004 | 成年後韓燼線 | 韓燼看過假家書 |
| `flag_pei_copied` | bool | false | ev_character_008 | 成年後睚眥鎮線 | 裴相公讀過並記下軍令 |
| `flag_met_pei` | bool | false | ev_character_014 | ev_character_008、ev_world_004 | 結識裴相公 |
| `flag_met_zhong` | bool | false | ev_character_010 | ev_world_004、ev_home_003 | 結識鍾先生（鎮岳司門路） |
| `flag_tan_read_three` | bool | false | ev_character_007 | ev_character_007 | 讓談瞎子算過命 |
| `flag_tan_prophecy` | bool | false | ev_character_007 | ev_character_007 | 聽到溺水預言 |
| `flag_tan_challenged` | bool | false | ev_character_007 | 成年後衡山線 | 對談瞎子說要去救 |
| `flag_tan_warning` | bool | false | ev_character_007 | ev_world_004、序章結算 | 談瞎子算出第八年大劫，家裡預作準備 |
| `flag_ev_character_007_seen` | bool | false | ev_character_007 | — | 第一次到算命攤 |
| `flag_monk_porridge` | bool | false | ev_character_012 | 成年後五台線 | 幫啞和尚施粥 |
| `flag_monk_approved` | bool | false | ev_character_012、ev_world_005 | ev_world_005、成年後五台線 | 啞和尚認可主角（擊敗不殺） |
| `flag_monk_turned_away` | bool | false | ev_character_012、ev_world_005 | ev_world_005、成年後五台線 | 啞和尚因主角殺人而離去 |
| `flag_monk_seen` | bool | false | ev_character_012 | ev_world_005 | 見過啞和尚出手 |
| `flag_followed_gengfu` | bool | false | ev_character_011 | 成年後夜雨樓線 | 跟蹤更夫走完全程 |
| `flag_gengfu_absent_seen` | bool | false | ev_character_011 | 成年後 | 發現更夫夜裡不在巡街路上 |
| `flag_dajiao_bridge` | bool | false | ev_character_009 | ev_home_002、ev_world_004、序章結算 | 幫大腳修過橋 |
| `flag_dajiao_tianzhu` | bool | false | ev_character_009 | ev_home_003 | 大腳指引主角去天柱山 |
| `flag_steward_grudge` | bool | false | ev_home_002 | 成年後桑梓莊線 | 宗家管事記仇 |
| `flag_got_lvjin` | bool | false | ev_world_005 | ev_world_004、ev_world_006、序章結算 | 得到樊三的綠巾 |
| `flag_foothill_asked` | bool | false | ev_world_005 | ev_world_004 | 逼問出綠林借糧計畫 |
| `flag_fan_saved_temple` | bool | false | ev_world_006 | 成年後綠林線 | 樊三在荒廟逼退更夫 |
| `flag_wei_held` | bool | false | ev_world_004 | ev_home_003、序章結算 | 縣尉守住北路口 |
| `mem_ya_heshang_spared` | bool | false | ev_character_012 | 成年後五台線 | 啞和尚記得主角擊敗不殺 |
| `ws_helan_fate` | enum | none | ev_home_004 | ev_character_014 | 賀蘭朔：hidden／told_father／officers／frozen |
| `ws_order_reader` | enum | none | ev_character_008 | 成年後 | 誰讀懂了軍令：yan／pei／han／sect／self |
| `ws_maliu` | enum | none | ev_character_006 | 成年後飛燕幫線 | 麻六：missed／ignored／lectured／let_go／apprentice／failed／reported |
| `ws_drown_saved` | bool | false | ev_character_007 | 成年後衡山線 | 周家小兒子是否得救 |
| `ws_bridge` | enum | none | ev_character_009 | ev_home_002 | 修橋：negotiated／forced／paid |
| `ws_zhong_asked` | enum | none | ev_character_010 | 成年後鎮岳司線 | 鍾先生打聽老韓：plain／lied／told／exposed |
| `ws_gengfu_secret` | enum | none | ev_character_011 | ev_world_006 | 更夫的秘密：kept／asked／told |
| `ws_gengfu_quit` | bool | false | ev_world_006 | 成年後夜雨樓線 | 晏更夫不接荒廟這一單 |
| `ws_yan_petition` | enum | none | ev_character_013 | ev_character_008、ev_world_004 | 狀子：delivered／sold |
| `ws_pei_message` | enum | none | ev_character_014 | 成年後雲夢線 | 傳話：meddled／honest／refused |
| `ws_foothill` | enum | none | ev_world_005 | ev_world_006、序章結算 | 山腳：fan_passed／paid／spared／killed／robbed／avoided |
| `flag_ev_character_006_done` | bool | false | ev_character_006 | — | 事件完成 |
| `flag_ev_character_007_done` | bool | false | ev_character_007 | — | 事件完成 |
| `flag_ev_character_008_done` | bool | false | ev_character_008 | — | 事件完成 |
| `flag_ev_character_009_done` | bool | false | ev_character_009 | — | 事件完成 |
| `flag_ev_character_010_done` | bool | false | ev_character_010 | — | 事件完成 |
| `flag_ev_character_011_done` | bool | false | ev_character_011 | — | 事件完成 |
| `flag_ev_character_012_done` | bool | false | ev_character_012 | — | 事件完成 |
| `flag_ev_character_013_done` | bool | false | ev_character_013 | — | 事件完成 |
| `flag_ev_character_014_done` | bool | false | ev_character_014 | — | 事件完成 |
| `flag_ev_home_004_done` | bool | false | ev_home_004 | — | 事件完成 |
| `flag_ev_world_005_done` | bool | false | ev_world_005 | — | 事件完成 |
| `flag_ev_world_006_done` | bool | false | ev_world_006 | — | 事件完成 |
| `flag_sect_knows_shahe` | bool | false | ev_character_008 | 成年後宗門路線 | 宗門師長讀過軍令（宗門線） |
| `flag_letter_doubt` | bool | false | ltr_home_001 | 成年後 | 看出家書「安好」兩字描過 |
| `flag_ltr_home_001_read` | bool | false | ltr_home_001 | — | 讀過入門後第一封家書 |
| `flag_ltr_player_warn_001_read` | bool | false | ltr_player_warn_001 | — | 收到父親回信 |
| `mem_zheng_shouzhuo_open_granary` | bool | false | ev_world_001 | 成年後家人台詞 | 父親記得主角勸他開倉 |
| `mem_zhou_shi_first_letter` | bool | false | ltr_player_warn_001 | 成年後家人台詞 | 母親記得主角頭一回寫信回家 |
| `mem_zheng_he_kite_promise` | bool | false | ev_home_001 | 成年後小妹台詞 | 小妹記得主角答應補風箏 |
## 系統呼叫 ID

| ID | 類型 | 使用事件 | 說明 |
|---|---|---|---|
| `bt_shitou_final` | 戰鬥 | ev_character_001 | 序章第一場完整戰鬥教學：廟會旁的老槐樹下與石頭了結一架（看破意圖、拆招、破綻） |
| `bt_huaili_gate` | 戰鬥 | ev_world_004 | 與韓燼守槐里鎮口 |
| `bt_shitou_01` | 戰鬥 | 小任務「和石頭打架」 | 序章教學：意圖、出招、氣勢（`bible/prologue.md` 7.3） |
| `bt_shitou_02` | 戰鬥 | 小任務「和石頭打架」 | 序章教學：拆招、動搖、破綻 |
| `bt_shitou_03` | 戰鬥 | 小任務「和石頭打架」 | 序章教學：虛招、決鬥身位 |
| `bt_father_spar` | 戰鬥 | 練武活動（待建事件） | 序章教學：招架三條件 |
| `bt_jujube` | 戰鬥 | 偷棗（待建事件） | 序章教學：隊伍戰、乘勢交棒、護身 |
| `bt_granary` | 戰鬥 | 小任務「夜守糧倉」 | 序章教學：擊敗或擊殺、逼降 |
| `bt_han_spar` | 戰鬥 | ev_character_003 之後 | 序章教學：招架後反擊、運功 |
| `ltr_home_001` | 書信 | ev_sect_002 | 入門後第一封家書 |
| `ltr_player_warn_001` | 書信 | rum_003 | 主角寫信勸家人預作準備 |
| `ma_biancheng_dao` | 武學 | ev_character_003 | 邊城刀法：韓燼傳授的祁連宗刀法 |
| `ev_home_003` | 事件 | ev_world_004 | 十六歲：成年，決定去向 |
| `item_han_jin_blade` | 物品 | ev_home_003 | 韓燼戰死後留下的刀 |
| `ev_insight_001` | 事件（待建） | 序章結算 | 韓燼守槐里頓悟孤城萬仞 |
| `bt_temple_raid` | 戰鬥 | ev_character_012 | 破廟護糧：三名綠林嘍囉 |
| `bt_foothill_formation` | 戰鬥 | ev_world_005 | 山腳攔路：五名綠林嘍囉結陣，吹哨者為陣眼（結陣教學） |
| `prm_sister_kite` | 承諾 | ev_home_001 | 答應小妹補風箏（承諾教學） |
| `prm_helan_secret` | 承諾 | ev_home_004 | 答應賀蘭朔保密 |
| `prm_maliu_bet` | 承諾 | ev_character_006 | 和麻六打賭 |
| `prm_gengfu_secret` | 承諾 | ev_character_011 | 答應更夫什麼也沒看見 |
| `item_misc_langtou_pai` | 物品 | ev_home_004 | 狼頭銅牌 |
| `item_misc_half_order_a` | 物品 | ev_home_004 | 半張軍令（柴房） |
| `item_misc_half_order_b` | 物品 | ev_world_006 | 另半張軍令（荒廟） |
| `item_misc_fake_letter` | 物品 | ev_world_006 | 假家書 |
| `item_acc_lvjin` | 物品 | ev_world_005 | 樊三的綠巾 |
