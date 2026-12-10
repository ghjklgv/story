extends Control
## 序章第一章可玩切片（元年，八歲）：開蒙 → 槐里走動與小任務 → 石頭三次打架、父親試手 → 柴房裡的人。
## 畫面全部以程式繪製，不讀 art/。正式劇本讀自 ../script/，示範劇本在 prologue_slice/。
## 人物、事件、數值僅供試玩，不成為正式設定。戰鬥教學依 bible/prologue.md 第 7 節（暫定）。

signal input_done(v)

const W := 1280.0
const H := 800.0
const MAPW := 860.0
const DLG := preload("res://prologue_dialogue.gd")
const COMBAT := preload("res://canvas_combat_demo.tscn")
const END_DAY := 270

const MONTHS := ["正月", "二月", "三月", "四月", "五月", "六月", "七月", "八月", "九月", "十月", "十一月", "十二月"]
const TRAITS := {"heart": ["情", "冷"], "mercy": ["仁", "狠"], "guile": ["正", "詭"], "temper": ["靜", "烈"], "order": ["守", "狂"]}

## 地點：地圖座標、場景、說明
const LOCS := {
	"home": {"name": "鄭家", "pos": Vector2(640, 560), "scene": "yard", "desc": "自家宅院。院子裡練拳，後頭是柴房。"},
	"gate": {"name": "鎮口老槐樹", "pos": Vector2(430, 120), "scene": "gate", "desc": "槐里的名字就從這棵樹來。過路的人都在樹下歇腳。"},
	"smithy": {"name": "鐵匠鋪", "pos": Vector2(590, 190), "scene": "smithy", "desc": "跛腳的老韓打鐵的地方。爐火從早燒到晚。"},
	"tea": {"name": "茶館", "pos": Vector2(290, 360), "scene": "tea", "desc": "說書人一拍醒木，半個鎮子的閒話都在這裡。"},
	"school": {"name": "私塾", "pos": Vector2(170, 250), "scene": "school", "desc": "顏先生的私塾。戒尺比書還常響。"},
	"market": {"name": "市集", "pos": Vector2(470, 460), "scene": "market", "desc": "五天一集。賣鹽的、賣布的、走街的貨郎。"},
	"shijia": {"name": "石家", "pos": Vector2(230, 600), "scene": "gate", "desc": "佃戶石家。門口一棵棗樹，石頭常蹲在樹下。"},
}

## 活動：消耗天數、效果。dlg 為示範劇本，counter 記第幾次來
const ACTS := {
	"train": {"loc": "home", "name": "練拳", "days": 10, "eff": {"stat_liliang": 2}, "note": "照父親教的七個架子，翻來覆去練了十天。"},
	"stance": {"loc": "home", "name": "扎馬步", "days": 5, "eff": {"stat_gengu_hou": 2, "stat_yizhi": 1, "aff_zheng_shouzhuo": 1}, "note": "每天卯時蹲在院子裡，腿抖得像篩糠。"},
	"water": {"loc": "home", "name": "挑水", "days": 5, "eff": {"stat_liliang": 1, "stat_gengu_hou": 1}, "note": "井邊到灶房，一天二十趟。"},
	"sister": {"loc": "home", "name": "陪阿禾玩", "days": 3, "eff": {"aff_zheng_he": 3, "trait_heart": -2}, "note": "阿禾要捉蜻蜓，捉了三天也沒捉到一隻。"},
	"rest": {"loc": "home", "name": "在家歇著", "days": 5, "eff": {}, "note": "什麼也沒做，日子也過去了。"},
	"sit": {"loc": "gate", "name": "樹下看人", "days": 2, "eff": {"stat_jianghu": 3}, "note": "挑擔的、趕驢的、背著包袱往南走的。看久了，就看得出誰是本地人。"},
	"school": {"loc": "school", "name": "背書", "days": 10, "eff": {"skill_wenmo": 5, "stat_yizhi": 1}, "dlg": "school", "counter": "school_visits"},
	"tea": {"loc": "tea", "name": "聽書", "days": 3, "eff": {"stat_jianghu": 8}, "counter": "tea_visits"},
	"bellows": {"loc": "smithy", "name": "幫老韓拉風箱", "days": 5, "eff": {"stat_liliang": 2, "skill_duanzao": 2, "aff_han_jin": 3}, "dlg": "han_bellows", "counter": "han_visits"},
	"tell_han": {"loc": "smithy", "name": "跟老韓說柴房的事", "days": 1, "eff": {}, "dlg": "han_stranger"},
	"market": {"loc": "market", "name": "跟娘趕集", "days": 5, "eff": {"skill_jingshang": 3, "stat_jianghu": 5, "aff_zhou_shi": 2}, "dlg": "market", "counter": "market_visits"},
	"fight": {"loc": "shijia", "name": "找石頭打架", "days": 2, "eff": {}, "dlg": "shitou_rep"},
}

const JOURNAL := {
	"note_rum_001": "說書人：天下九宗各據名山；三年一回論劍。",
	"note_han_north": "鐵匠老韓：歇手時不喝酒，站在門口望北邊。",
	"note_han_hand": "鐵匠老韓：跛著一條腿，握鎚的手卻一下也不晃。",
	"note_peddler": "走街的貨郎：攤上的東西一天一個樣，娘說來路不明。",
	"note_new_watchman": "新來的更夫：白天睡覺，臉白得不像曬過太陽。",
	"note_stranger": "柴房裡的人：胡人，要找鎮上打鐵的韓，說「沙河堡的人來了」。",
	"note_han_forge_night": "老韓聽到「胡人」兩個字，那夜爐火燒到天亮。",
	"note_oilcloth": "柴堆底下的油布包：半張紙、一方紅印，和一塊狼頭銅牌。",
}

## 說話者的顯示名與立繪
const SPEAKERS := {
	"zheng-shouzhuo": {"name": "鄭守拙", "robe": "#56687a", "robe2": "#27323e", "hair": "bun", "skin": "#e2c29c"},
	"zhou-shi": {"name": "周氏", "robe": "#8c5a48", "robe2": "#4a2c24", "hair": "bun_f", "skin": "#ecd0ae"},
	"zheng-he": {"name": "阿禾", "robe": "#e09a92", "robe2": "#a8605a", "hair": "twin", "skin": "#f0d4b4", "kid": 0.58},
	"shi-tou": {"name": "石頭", "robe": "#8a7650", "robe2": "#4a3c26", "hair": "messy", "skin": "#c89a6c", "kid": 0.66},
	"han-jin": {"name": "老韓", "robe": "#3e3834", "robe2": "#1c1816", "hair": "band", "skin": "#b58a62", "big": 1.12, "apron": true},
	"npc_teacher_yan": {"name": "顏先生", "robe": "#cfc6ae", "robe2": "#8a826c", "hair": "cap", "skin": "#e8cca8"},
	"npc_storyteller": {"name": "說書人", "robe": "#6c4c6a", "robe2": "#3a2838", "hair": "cap", "skin": "#e0bf98"},
	"npc_teahouse_guest": {"name": "茶客", "robe": "#6e6a58", "robe2": "#3a3830", "hair": "bun", "skin": "#d8b48c"},
	"npc_village_kid": {"name": "鄉里孩子", "robe": "#7a8a5a", "robe2": "#45502e", "hair": "messy", "skin": "#d0a478", "kid": 0.6},
	"npc_wounded": {"name": "柴房裡的人", "robe": "#6a543c", "robe2": "#33281c", "hair": "braid", "skin": "#c8a07a", "fur": true},
	"npc_constable": {"name": "官差", "robe": "#6a2e2a", "robe2": "#331614", "hair": "cap", "skin": "#d4ac84"},
}

var S: Dictionary = {}
var day := 0
var journal: Array = []
var history: Array = []
var events_done: Dictionary = {}
var chaifang_day := -1
var fights := {"win": 0, "lose": 0, "draw": 0}
var parry_total := 0
var waiting := ""
var sel_loc := "home"
var hover_loc := ""
var in_dialogue := false
var dlg_scene := "yard"
var dlg_night := false
var cast: Array = []
var speaker_now := ""
var battle = null
var gt := 0.0
var toast_text := ""
var toast_t := -10.0
var font: SystemFont

var map_view: Control
var side: VBoxContainer
var date_label: Label
var stat_label: Label
var rel_label: Label
var loc_title: Label
var loc_desc: Label
var act_box: VBoxContainer
var hist_label: Label
var dlg_view: Control
var dlg_box: PanelContainer
var name_label: Label
var text_label: Label
var choice_box: VBoxContainer
var overlay: Control

func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	font = SystemFont.new()
	font.font_names = PackedStringArray(["PingFang TC", "Heiti TC", "Microsoft JhengHei", "Noto Sans CJK TC", "Microsoft YaHei"])
	var th := Theme.new()
	th.default_font = font
	th.default_font_size = 15
	theme = th
	_build()
	if not get_meta("no_autorun", false):
		run()

# ============================================================
# 介面
# ============================================================
func _style(bg: Color, border: Color, radius := 6, bw := 1) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.border_color = border
	s.set_border_width_all(bw)
	s.set_corner_radius_all(radius)
	s.content_margin_left = 12
	s.content_margin_right = 12
	s.content_margin_top = 8
	s.content_margin_bottom = 8
	return s

func _label(t: String, size_px: int, col: Color) -> Label:
	var l := Label.new()
	l.text = t
	l.add_theme_font_size_override("font_size", size_px)
	l.add_theme_color_override("font_color", col)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return l

func _button(t: String, cb: Callable, sub := "") -> Button:
	var b := Button.new()
	b.text = t + (("　" + sub) if sub != "" else "")
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.focus_mode = Control.FOCUS_NONE
	b.add_theme_stylebox_override("normal", _style(Color("#2b2620"), Color("#4a3f31")))
	b.add_theme_stylebox_override("hover", _style(Color("#3a3228"), Color("#c9a35a")))
	b.add_theme_stylebox_override("pressed", _style(Color("#3a3228"), Color("#c9a35a")))
	b.add_theme_stylebox_override("disabled", _style(Color("#24201b"), Color("#3a3228")))
	b.add_theme_color_override("font_color", Color("#efe6d4"))
	b.add_theme_color_override("font_disabled_color", Color("#6f6352"))
	b.pressed.connect(cb)
	return b

func _build() -> void:
	map_view = Control.new()
	map_view.position = Vector2.ZERO
	map_view.size = Vector2(MAPW, H)
	map_view.draw.connect(_draw_map.bind(map_view))
	map_view.gui_input.connect(_map_input)
	add_child(map_view)

	var panel := PanelContainer.new()
	panel.position = Vector2(MAPW, 0)
	panel.size = Vector2(W - MAPW, H)
	panel.add_theme_stylebox_override("panel", _style(Color("#17130f"), Color("#3a3228"), 0, 0))
	add_child(panel)
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	panel.add_child(scroll)
	side = VBoxContainer.new()
	side.custom_minimum_size = Vector2(W - MAPW - 28, 0)
	side.add_theme_constant_override("separation", 8)
	scroll.add_child(side)
	date_label = _label("", 20, Color("#f0d79a"))
	side.add_child(date_label)
	stat_label = _label("", 13, Color("#c8bca6"))
	side.add_child(stat_label)
	rel_label = _label("", 13, Color("#a89b85"))
	side.add_child(rel_label)
	side.add_child(HSeparator.new())
	loc_title = _label("", 18, Color("#e8d5a8"))
	side.add_child(loc_title)
	loc_desc = _label("", 13, Color("#a89b85"))
	side.add_child(loc_desc)
	act_box = VBoxContainer.new()
	act_box.add_theme_constant_override("separation", 5)
	side.add_child(act_box)
	side.add_child(HSeparator.new())
	side.add_child(_button("江湖錄", _show_journal))
	hist_label = _label("", 12, Color("#8f8370"))
	side.add_child(hist_label)

	dlg_view = Control.new()
	dlg_view.position = Vector2.ZERO
	dlg_view.size = Vector2(W, H)
	dlg_view.visible = false
	dlg_view.mouse_filter = Control.MOUSE_FILTER_STOP
	dlg_view.draw.connect(_draw_dialogue.bind(dlg_view))
	dlg_view.gui_input.connect(_dlg_input)
	add_child(dlg_view)
	dlg_box = PanelContainer.new()
	dlg_box.position = Vector2(120, 590)
	dlg_box.size = Vector2(1040, 190)
	dlg_box.add_theme_stylebox_override("panel", _style(Color(0.07, 0.06, 0.05, 0.93), Color(0.78, 0.67, 0.47, 0.4), 10))
	dlg_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	dlg_view.add_child(dlg_box)
	var dv := VBoxContainer.new()
	dv.mouse_filter = Control.MOUSE_FILTER_IGNORE
	dlg_box.add_child(dv)
	name_label = _label("", 18, Color("#f0d79a"))
	dv.add_child(name_label)
	text_label = _label("", 19, Color("#efe6d4"))
	text_label.custom_minimum_size = Vector2(1000, 0)
	dv.add_child(text_label)
	choice_box = VBoxContainer.new()
	choice_box.position = Vector2(300, 300)
	choice_box.size = Vector2(680, 0)
	choice_box.add_theme_constant_override("separation", 8)
	dlg_view.add_child(choice_box)

	overlay = Control.new()
	overlay.size = Vector2(W, H)
	overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	overlay.draw.connect(_draw_overlay.bind(overlay))
	add_child(overlay)

func _process(delta: float) -> void:
	gt += delta
	if map_view.visible:
		map_view.queue_redraw()
	if dlg_view.visible:
		dlg_view.queue_redraw()
	overlay.queue_redraw()

func toast(t: String) -> void:
	toast_text = t
	toast_t = gt
	history.push_front(t)
	if history.size() > 8:
		history.pop_back()

# ============================================================
# 狀態
# ============================================================
func _init_state(gender: String, given: String, zi: String, sister: String) -> void:
	var f := gender == "female"
	S = {
		"player_gender": gender, "player_given": given, "player_zi": zi, "player_name": "鄭" + given, "sister_name": sister,
		"p_he": "她" if f else "他", "p_polite": "姑娘" if f else "兄台", "p_hero": "女俠" if f else "少俠",
		"p_young": "小姐" if f else "公子", "p_sibling": "姊姊" if f else "哥哥",
		"player_sect": "none",
		"trait_heart": 0, "trait_mercy": 0, "trait_guile": 0, "trait_temper": 0, "trait_order": 0,
		"stat_liliang": 20, "stat_minjie": 20, "stat_gengu_hou": 10, "stat_yizhi": 20, "stat_jianghu": 0,
		"skill_wenmo": 0, "skill_jingshang": 0, "skill_duanzao": 0,
		"aff_zheng_shouzhuo": 30, "aff_zhou_shi": 30, "aff_zheng_he": 40, "aff_shi_tou": -10, "res_shi_tou": 0, "aff_han_jin": 0,
		"ma_sang_zi_quan_layer": 0, "train_count": 0, "parry_count": 0, "new_watchman": false,
	}

func _dominant() -> String:
	var best := "none"
	var bv := 39
	for k in TRAITS:
		var v: int = S.get("trait_" + k, 0)
		if absi(v) > bv:
			bv = absi(v)
			best = k + ("+" if v > 0 else "-")
	return best

func date_text(d: int) -> String:
	var m := 2 + d / 30
	var dd := d % 30 + 1
	var dn := ""
	if dd <= 10:
		dn = "初" + ["一", "二", "三", "四", "五", "六", "七", "八", "九", "十"][dd - 1]
	elif dd < 20:
		dn = "十" + ["一", "二", "三", "四", "五", "六", "七", "八", "九"][dd - 11]
	elif dd == 20:
		dn = "二十"
	elif dd < 30:
		dn = "廿" + ["一", "二", "三", "四", "五", "六", "七", "八", "九"][dd - 21]
	else:
		dn = "三十"
	return "元年 %s%s" % [MONTHS[mini(m, 11)], dn]

func season(d: int) -> String:
	var m := 3 + d / 30
	if m <= 4:
		return "spring"
	if m <= 7:
		return "summer"
	if m <= 10:
		return "autumn"
	return "winter"

func _season_name(s: String) -> String:
	return {"spring": "春", "summer": "夏", "autumn": "秋", "winter": "冬"}[s]

func _eff_text(eff: Dictionary) -> String:
	var names := {"stat_liliang": "力量", "stat_minjie": "敏捷", "stat_gengu_hou": "根骨", "stat_yizhi": "意志", "stat_jianghu": "江湖閱歷",
		"skill_wenmo": "文墨", "skill_jingshang": "經商", "skill_duanzao": "鍛造", "aff_zheng_shouzhuo": "父親好感", "aff_zhou_shi": "母親好感",
		"aff_zheng_he": "阿禾好感", "aff_han_jin": "老韓好感", "trait_heart": "情"}
	var parts: Array = []
	for k in eff:
		if names.has(k):
			parts.append("%s%s" % [names[k], ("+%d" % eff[k]) if k != "trait_heart" else ""])
	return "、".join(parts)

func _apply(eff: Dictionary) -> void:
	for k in eff:
		S[k] = S.get(k, 0) + eff[k]

# ============================================================
# 主流程
# ============================================================
func run() -> void:
	await _creation()
	await play("res://../script/home/ev_home_001.dialogue", "yard")
	_after_learn()
	events_done["open"] = true
	while true:
		await _run_due_events()
		if events_done.has("ending"):
			break
		_refresh_side()
		_show_map(true)
		waiting = "map"
		var act = await input_done
		waiting = ""
		await do_activity(act)
	await _show_end()

func _creation() -> void:
	waiting = "create"
	var box := PanelContainer.new()
	box.position = Vector2(360, 170)
	box.size = Vector2(560, 440)
	box.add_theme_stylebox_override("panel", _style(Color("#1d1813"), Color("#8a7350"), 10))
	add_child(box)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	box.add_child(v)
	v.add_child(_label("槐里・第一章　柴房裡的人", 24, Color("#f0d79a")))
	v.add_child(_label("序章可玩切片（示範）。元年春到冬，主角八歲。畫面程式繪製，人物、事件與數值僅供試玩。", 13, Color("#a89b85")))
	var g := HBoxContainer.new()
	var male := CheckBox.new()
	male.text = "男"
	male.button_pressed = true
	var female := CheckBox.new()
	female.text = "女"
	var grp := ButtonGroup.new()
	male.button_group = grp
	female.button_group = grp
	g.add_child(_label("性別　", 15, Color("#e8d5a8")))
	g.add_child(male)
	g.add_child(female)
	v.add_child(g)
	var given := _line_edit(v, "名（姓鄭）", "安")
	var zi := _line_edit(v, "字", "子寧")
	var sister := _line_edit(v, "小妹的名", "禾")
	v.add_child(_button("開始", func(): input_done.emit({"gender": "female" if female.button_pressed else "male", "given": given.text, "zi": zi.text, "sister": sister.text})))
	var r: Dictionary = await input_done
	box.queue_free()
	var gv: String = r.get("given", "安").strip_edges()
	_init_state(r.get("gender", "male"), gv if gv != "" else "安", r.get("zi", "子寧"), r.get("sister", "禾"))
	waiting = ""

func _line_edit(v: VBoxContainer, label: String, def: String) -> LineEdit:
	var h := HBoxContainer.new()
	h.add_child(_label(label + "　", 15, Color("#e8d5a8")))
	var e := LineEdit.new()
	e.text = def
	e.max_length = 4
	e.custom_minimum_size = Vector2(160, 0)
	h.add_child(e)
	v.add_child(h)
	return e

func _after_learn() -> void:
	var layer: int = S.get("ma_sang_zi_quan_layer", 0)
	if layer >= 2 and not S.get("flag_learned_ding", false):
		S["flag_learned_ding"] = true
		toast("桑梓拳練到第二層：學會「頂心肘」")

## 依序檢查到期的事件；角色主動找上門，不等主角
func _run_due_events() -> void:
	var guard := 0
	while guard < 20:
		guard += 1
		var e := _next_due()
		if e == "":
			return
		events_done[e] = true
		match e:
			"shitou_01": await play_slice("shitou_01", "yard")
			"father_spar": await play_slice("father_spar", "yard")
			"shitou_02": await play_slice("shitou_02", "yard")
			"shitou_03": await play_slice("shitou_03", "gate")
			"watchman":
				S["new_watchman"] = true
				toast("鎮上來了個新更夫，夜裡的梆子聲換了個節奏。")
			"chaifang":
				chaifang_day = day
				dlg_night = true
				await play_slice("chaifang", "shed", true)
			"chaifang_2": await play_slice("chaifang_2", "shed", true)
			"chaifang_end": await play_slice("chaifang_end", "shed")
			"ending": await play_slice("ending", "gate")

func _next_due() -> String:
	var f := func(k): return S.get(k, false)
	var c := [
		["shitou_01", day >= 12],
		["father_spar", f.call("flag_shitou_01_done") and (S.get("train_count", 0) >= 1 or day >= 60)],
		["shitou_02", day >= 95 and f.call("flag_shitou_01_done")],
		["shitou_03", day >= 160 and f.call("flag_shitou_02_done")],
		["watchman", day >= 228],
		["chaifang", day >= 240],
		["chaifang_2", chaifang_day >= 0 and day >= chaifang_day + 4 and not f.call("flag_called_constable")],
		["chaifang_end", chaifang_day >= 0 and day >= chaifang_day + 8],
		["ending", events_done.has("chaifang_end") or day >= END_DAY + 20],
	]
	for e in c:
		if e[1] and not events_done.has(e[0]):
			return e[0]
	return ""

func available_acts(loc: String) -> Array:
	var out: Array = []
	for id in ACTS:
		var a: Dictionary = ACTS[id]
		if a.loc != loc:
			continue
		if id == "fight" and not S.get("flag_shitou_01_done", false):
			continue
		if id == "tell_han" and not (chaifang_day >= 0 and (S.get("flag_hid_stranger", false) or S.get("flag_told_father_stranger", false)) and not S.get("flag_told_han", false) and not events_done.has("chaifang_end")):
			continue
		if id == "train" and S.get("ma_sang_zi_quan_layer", 0) >= 3:
			continue
		out.append(id)
	return out

func do_activity(id: String) -> void:
	var a: Dictionary = ACTS[id]
	if a.has("counter"):
		S[a.counter] = S.get(a.counter, 0) + 1
	if id == "train":
		S["train_count"] = S.get("train_count", 0) + 1
		S["ma_sang_zi_quan_layer"] = mini(3, S.get("ma_sang_zi_quan_layer", 1) + (1 if S.train_count % 2 == 0 else 0))
	_apply(a.eff)
	day += int(a.days)
	var scene: String = LOCS[a.loc].scene
	if id == "tea":
		if S.tea_visits == 1:
			await play("res://../script/rumor/rum_001.dialogue", "tea")
			if S.get("flag_rum_001_heard", false):
				_record("note_rum_001")
		else:
			await play_slice("teahouse", "tea")
	elif a.has("dlg"):
		await play_slice(a.dlg, scene)
	var eff := _eff_text(a.eff)
	toast("%s：%s%s" % [a.name, a.get("note", "過了 %d 天。" % a.days), ("（" + eff + "）") if eff != "" else ""])
	_after_learn()

func _record(id: String) -> void:
	if not journal.has(id):
		journal.append(id)
		toast("江湖錄記下一筆。槐里似乎還藏著別的事。")

# ============================================================
# 對話
# ============================================================
func play_slice(name: String, scene: String, night := false) -> void:
	await play("res://prologue_slice/%s.dialogue" % name, scene, night)

func play(path: String, scene: String, night := false) -> void:
	var D = DLG.new()
	S["dominant_trait"] = _dominant()
	var full := (ProjectSettings.globalize_path("res://") + path.substr(6)).simplify_path() if path.begins_with("res://..") else path
	if not D.load_file(full, S):
		push_error(D.error)
		toast("劇本讀取失敗：" + D.error)
		return
	dlg_scene = scene
	dlg_night = night
	cast = ["player"]
	speaker_now = ""
	_show_map(false)
	dlg_view.visible = true
	in_dialogue = true
	while true:
		var st: Dictionary = D.next()
		if st.t == "end":
			break
		if st.t == "line":
			await _show_line(st)
		elif st.t == "choice":
			var i: int = await _show_choices(st.options)
			D.choose(i)
		elif st.t == "call":
			await _do_call(D, st)
	if D.error != "":
		push_error(D.error)
	in_dialogue = false
	dlg_view.visible = false
	text_label.text = ""
	name_label.text = ""

func speaker_name(who: String) -> String:
	if who == "player":
		return S.player_given
	if who == "zheng-he":
		return "阿" + S.sister_name
	if SPEAKERS.has(who):
		return SPEAKERS[who].name
	return ""

func _show_line(st: Dictionary) -> void:
	var who: String = st.who
	speaker_now = who
	if who != "narrator" and not cast.has(who):
		cast.append(who)
		if cast.size() > 3:
			cast.remove_at(0 if cast[0] != "player" else 1)
	name_label.text = speaker_name(who) if who != "narrator" else ""
	text_label.text = st.text if who != "narrator" else st.text
	text_label.add_theme_color_override("font_color", Color("#d8ccb4") if who == "narrator" else Color("#efe6d4"))
	waiting = "line"
	await input_done
	waiting = ""

func _show_choices(opts: Array) -> int:
	for c in choice_box.get_children():
		c.queue_free()
	for i in range(opts.size()):
		choice_box.add_child(_button("%d. %s" % [i + 1, opts[i]], func(): input_done.emit(i)))
	waiting = "choice"
	var i: int = await input_done
	waiting = ""
	for c in choice_box.get_children():
		c.queue_free()
	return i

func _do_call(D, st: Dictionary) -> void:
	match st.fn:
		"start_battle":
			dlg_view.visible = false
			var r: String = await run_battle(st.args[0])
			D.battle_result = r
			dlg_view.visible = true
		"learn_martial":
			var key := "%s_layer" % st.args[0]
			S[key] = maxi(S.get(key, 0), int(st.args[1]))
			toast("學會桑梓拳（入門）：沖拳、截拳、掃腿")
		"record":
			_record(st.args[0])
		"advance_time":
			day += int(st.args[1])
		_:
			pass

func _dlg_input(ev: InputEvent) -> void:
	if waiting == "line" and ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT:
		input_done.emit(null)

func _unhandled_input(ev: InputEvent) -> void:
	if ev is InputEventKey and ev.pressed and not ev.echo:
		if waiting == "line" and ev.keycode in [KEY_ENTER, KEY_SPACE, KEY_KP_ENTER]:
			input_done.emit(null)
		elif waiting == "choice" and ev.keycode >= KEY_1 and ev.keycode <= KEY_9:
			var i: int = ev.keycode - KEY_1
			if i < choice_box.get_child_count():
				input_done.emit(i)

# ============================================================
# 戰鬥
# ============================================================
func hero_unit(mo := 0) -> Dictionary:
	var layer: int = S.get("ma_sang_zi_quan_layer", 1)
	var skills := ["sz_chong", "sz_jie", "sz_sao"]
	if layer >= 2:
		skills.append("sz_ding")
	var f: bool = S.player_gender == "female"
	return {"id": "hero", "name": S.player_given, "short": S.player_given.substr(0, 1), "side": "ally", "row": "front", "slot": 0, "el": "none",
		"maxhp": 60 + int(S.stat_gengu_hou) / 2 + int(S.stat_liliang) / 4, "maxmp": 0, "atk": 9.0 + S.stat_liliang * 0.08, "def": 1.0,
		"spd": 10.0 + S.stat_minjie * 0.04, "mo": mo, "skills": skills,
		"arts": ["sangzi"] if S.get("flag_father_spar_done", false) or S.get("_in_father_spar", false) else [],
		"look": {"robe": Color("#c9b48a") if not f else Color("#c99aa0"), "robe2": Color("#7a6648") if not f else Color("#7a5056"), "pants": Color("#3b3530"),
			"sash": Color("#a8412f"), "weapon": "", "hair": "twin" if f else "bun", "skin": Color("#ecd0ae"), "small": 0.74}}

func shitou_unit(tier: int) -> Dictionary:
	return {"name": "石頭", "short": "石", "maxhp": [64, 64, 95, 110][tier], "atk": [10.0, 10.0, 14.0, 15.0][tier], "def": 0.0, "spd": 10.8,
		"stagger_max": [45.0, 45.0, 60.0, 70.0][tier], "break_turns": 1,
		"look": {"robe": Color("#8a7650"), "robe2": Color("#4a3c26"), "pants": Color("#3b3328"), "sash": Color("#6b5a2a"), "weapon": "", "hair": "messy", "skin": Color("#c89a6c"), "small": 0.76}}

func battle_setup(id: String) -> Dictionary:
	var sib: String = S.p_sibling
	var tier := 3 if S.get("flag_shitou_03_done", false) else (2 if S.get("flag_shitou_02_done", false) else 1)
	var shout := {"punch": ["看拳！", "吃我一拳！"], "headbutt": ["看我的頭槌！"], "pole": ["戳死你！"]}
	var base := {"scene": "tree", "season": season(day), "no_window": true, "items": 0, "allies": [hero_unit()], "shout": shout,
		"end": {"win": "石頭倒了", "lose": "被按在地上", "draw": "誰也打不動了"}}
	match id:
		"bt_shitou_01":
			base.merge({"title": "石頭找上門", "subtitle": "看他頭上：那是他下一手", "enemy": shitou_unit(1),
				"cycle": ["punch", "punch", "headbutt", "punch", "headbutt"],
				"coach": {
					"start": ["boss", "鄭家的，有種別跑！", "石頭頭上的字就是他下一手要做的事。他藏不住，每次都會先喊出來。"],
					"menu": ["", "阿禾：「%s，他打人之前都會先喊！」" % sib, "沖拳不耗氣勢，打中還累積一點氣勢。氣勢是出好招的本錢。"],
					"broke": ["boss", "哎喲！", "動搖累積滿了，他露出破綻：這時打他傷害加倍。打出破綻還能多一手（乘勢）。"],
					"chain": ["", "", "乘勢：這一手不必等行動軸，現在就出手。"],
					"win": ["boss", "……不算！"], "lose": ["boss", "服不服？"]}}, true)
		"bt_father_spar":
			S["_in_father_spar"] = true
			base.merge({"title": "父親試手", "subtitle": "接住三拳", "scene": "yard", "allies": [hero_unit(2)],
				"enemy": {"name": "鄭守拙", "short": "父", "maxhp": 300, "atk": 12.0, "def": 4.0, "spd": 9.0, "stagger_max": 999.0,
					"look": {"robe": Color("#56687a"), "robe2": Color("#27323e"), "pants": Color("#22262c"), "sash": Color("#d0a24c"), "weapon": "", "hair": "bun", "skin": Color("#e2c29c")}},
				"cycle": ["spar", "spar", "feint", "spar_heavy", "spar", "feint"], "spar_attacks": 6, "shout": {},
				"end": {"draw": "今天到這裡", "lose": "被父親扶起來", "win": "父親收了架子"},
				"coach": {
					"start": ["boss", "看清楚了，再接。", "招架是自動的：看得見他的招、身上留著至少 1 點氣勢、自己的武學接得住，三樣都有就會接。桑梓拳接得住拳腳，叫「硬接」。"],
					"can_parry": ["boss", "這一拳，接。", "你頭上標著「可硬接」：輪到他出手時你會自動接下，用掉 1 點氣勢，只吃六成傷，還讓他動搖。"],
					"parry": ["boss", "好。"],
					"no_mo": ["boss", "手裡沒留著勁，拿什麼擋？", "氣勢是 0，接不住。先用沖拳攢一點。"],
					"no_mo_hit": ["boss", "手裡沒留著勁，拿什麼擋？", "氣勢是 0，接不住。先用沖拳攢一點。"],
					"hidden": ["", "父親的手一晃，看不出要從哪邊來。", "他頭上是「？」：虛招。看不清的招，接不住。"],
					"hidden_hit": ["boss", "沒看清的拳，別去接。"],
					"draw": ["boss", "今天到這裡。"]}}, true)
		"bt_shitou_02":
			base.merge({"title": "石頭又來了", "subtitle": "他練了新招", "scene": "yard", "enemy": shitou_unit(2),
				"cycle": ["punch", "pounce_charge", "headbutt", "punch", "pounce_charge", "punch", "headbutt"],
				"coach": {
					"start": ["boss", "上回不算！", "教過的照樣用：看意圖、攢氣勢、留一點氣勢招架。"],
					"charging": ["boss", "這招我練了三天！", "他在蓄力，下一手是飛撲。現在用「截拳」打中他就能打斷（拆招）；或者留著氣勢硬接，撐過去他會力竭。"],
					"interrupt": ["boss", "你、你偷看我練功！", "打斷就是拆招：他會累積很多動搖。"],
					"exhaust": ["", "石頭撲了個空，趴在地上。", "大招放完收不住，會露出破綻：撐過去也是一種拆法。"],
					"broke": ["boss", "哎喲！", "破綻中挨打傷害加倍，「頂心肘」這種重招最划算。"],
					"win": ["boss", "你偷看我練功！"], "lose": ["boss", "看見沒？三天！"]}}, true)
		"bt_shitou_03":
			base.merge({"title": "曬穀場", "subtitle": "石頭手裡藏著東西", "enemy": shitou_unit(3), "duel": true, "max_turns": 16,
				"cycle": ["punch", "dirt", "pole_grab", "pole", "pole", "punch", "pounce_charge", "dirt", "headbutt"],
				"coach": {
					"start": ["boss", "這回你死定了。", "決鬥有身位：貼身、中距、遠距。拳要貼身才有全力。"],
					"hidden": ["", "石頭笑得古怪，什麼都沒喊。", "他頭上是「？」：虛招。看不出來的招接不住，只能挨，或先把他打出破綻。"],
					"hidden_hit": ["", "一把土撒在臉上，眼睛睜不開。", "虛招不只傷人，還散了你一點氣勢。"],
					"far": ["boss", "有本事過來啊！", "他退到遠處用竹竿戳。遠距時拳只有一半威力。"],
					"far_menu": ["", "", "按「上步」搶回貼身，或在遠處硬打（威力減半）。上步要花一手。"],
					"close": ["boss", "別、別過來！"],
					"draw": ["boss", "……打不動了。"], "win": ["boss", "撒土也不行……"], "lose": ["boss", "服了吧？"]}}, true)
		"bt_shitou_rep":
			var cyc := ["punch", "punch", "headbutt"]
			if tier >= 2:
				cyc = ["punch", "pounce_charge", "headbutt", "punch"]
			if tier >= 3:
				cyc = ["punch", "dirt", "pounce_charge", "headbutt", "punch"]
			base.merge({"title": "棗樹底下", "subtitle": "", "scene": "tree", "enemy": shitou_unit(tier), "cycle": cyc, "max_turns": 14, "coach": {}}, true)
	return base

func run_battle(id: String) -> String:
	var cfg := battle_setup(id)
	var g = COMBAT.instantiate()
	g.setup = cfg
	g.auto_start = false
	battle = g
	add_child(g)
	await get_tree().process_frame
	g.start_battle()
	var r: String = await g.battle_finished
	S["parry_count"] = g.stats.parry
	parry_total += g.stats.parry
	S.erase("_in_father_spar")
	fights[r] += 1
	battle = null
	g.queue_free()
	await get_tree().process_frame
	return r

# ============================================================
# 地圖
# ============================================================
func _show_map(v: bool) -> void:
	map_view.visible = v
	side.get_parent().get_parent().visible = v
	if v:
		_refresh_side()

func _refresh_side() -> void:
	date_label.text = "%s（%s）　%s八歲" % [date_text(day), _season_name(season(day)), S.player_name]
	var dom := _dominant()
	var dt := "未定"
	if dom != "none":
		dt = TRAITS[dom.substr(0, dom.length() - 1)][1 if dom.ends_with("+") else 0]
	var tl: Array = []
	for k in TRAITS:
		var v: int = S.get("trait_" + k, 0)
		if v != 0:
			tl.append("%s%d" % [TRAITS[k][1 if v > 0 else 0], absi(v)])
	stat_label.text = "性格：%s（%s）\n力量 %d　敏捷 %d　根骨 %d　意志 %d\n文墨 %d　江湖閱歷 %d　桑梓拳 第 %d 層\n打架：勝 %d　負 %d　平 %d　招架 %d 次" % [
		dt, "、".join(tl) if not tl.is_empty() else "尚無偏向", S.stat_liliang, S.stat_minjie, S.stat_gengu_hou, S.stat_yizhi,
		S.skill_wenmo, S.stat_jianghu, S.ma_sang_zi_quan_layer, fights.win, fights.lose, fights.draw, parry_total]
	rel_label.text = "父親 %d　娘 %d　阿%s %d\n石頭 好感 %d・敬重 %d　老韓 %d" % [S.aff_zheng_shouzhuo, S.aff_zhou_shi, S.sister_name, S.aff_zheng_he, S.aff_shi_tou, S.res_shi_tou, S.aff_han_jin]
	var L: Dictionary = LOCS[sel_loc]
	loc_title.text = L.name
	loc_desc.text = L.desc
	for c in act_box.get_children():
		c.queue_free()
	var acts := available_acts(sel_loc)
	if acts.is_empty():
		act_box.add_child(_label("這裡現在沒什麼事可做。", 13, Color("#8f8370")))
	for id in acts:
		var a: Dictionary = ACTS[id]
		var eff := _eff_text(a.eff)
		act_box.add_child(_button(a.name, _pick_act.bind(id), "%d 天%s" % [a.days, ("・" + eff) if eff != "" else ""]))
	hist_label.text = "\n".join(history.slice(0, 5))

func _pick_act(id: String) -> void:
	if waiting == "map":
		input_done.emit(id)

func _map_input(ev: InputEvent) -> void:
	if ev is InputEventMouseMotion:
		hover_loc = _loc_at(ev.position)
	elif ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT:
		var l := _loc_at(ev.position)
		if l != "":
			sel_loc = l
			_refresh_side()

func _loc_at(p: Vector2) -> String:
	for id in LOCS:
		if p.distance_to(LOCS[id].pos) < 46.0:
			return id
	return ""

func _show_journal() -> void:
	var lines: Array = journal.map(func(j): return "・" + JOURNAL[j])
	toast("江湖錄（%d）" % journal.size())
	var p := AcceptDialog.new()
	p.title = "江湖錄"
	p.dialog_text = "\n".join(lines) if not lines.is_empty() else "還沒有記下什麼。"
	add_child(p)
	p.popup_centered(Vector2i(520, 360))

# ============================================================
# 繪圖：地圖
# ============================================================
func _season_cols(s: String) -> Dictionary:
	match s:
		"spring": return {"ground": Color("#8fa86a"), "field": Color("#a9c07a"), "field2": Color("#7f9a58"), "tree": Color("#5f8a4c"), "water": Color("#6a9ab0")}
		"summer": return {"ground": Color("#7a9a58"), "field": Color("#5f8a3c"), "field2": Color("#8aa84a"), "tree": Color("#3f6e34"), "water": Color("#5a8aa0")}
		"autumn": return {"ground": Color("#b0995c"), "field": Color("#d0b060"), "field2": Color("#a8883a"), "tree": Color("#c08a3a"), "water": Color("#6a8a98")}
	return {"ground": Color("#d8dcd8"), "field": Color("#e8ece8"), "field2": Color("#c8ccc8"), "tree": Color("#7a8a7a"), "water": Color("#9ab4c4")}

func _draw_map(L: Control) -> void:
	var s := season(day)
	var c := _season_cols(s)
	L.draw_rect(Rect2(0, 0, MAPW, H), c.ground)
	var R := RandomNumberGenerator.new()
	R.seed = 5
	for i in range(26):
		var r := Rect2(R.randf() * MAPW, R.randf() * 700, 70 + R.randf() * 90, 40 + R.randf() * 60)
		if r.get_center().distance_to(Vector2(430, 420)) < 260:
			continue
		L.draw_rect(r, c.field if i % 2 == 0 else c.field2)
		for k in range(4):
			L.draw_line(Vector2(r.position.x, r.position.y + r.size.y * k / 4.0), Vector2(r.end.x, r.position.y + r.size.y * k / 4.0), Color(0, 0, 0, 0.06), 1.0)
	# 淮河
	var river := PackedVector2Array()
	for i in range(0, 900, 20):
		river.append(Vector2(i, 712 + sin(i * 0.012) * 14))
	river.append(Vector2(MAPW, H))
	river.append(Vector2(0, H))
	L.draw_colored_polygon(river, c.water)
	for i in range(14):
		var x := fmod(i * 70.0 + gt * 12.0, MAPW)
		L.draw_line(Vector2(x, 745 + (i % 3) * 14), Vector2(x + 26, 745 + (i % 3) * 14), Color(1, 1, 1, 0.25), 2.0)
	_text(L, Vector2(760, 770), "淮河", 15, Color(1, 1, 1, 0.6))
	# 路
	var road := Color("#c8b48a") if s != "winter" else Color("#b8b0a4")
	L.draw_line(Vector2(40, 420), Vector2(820, 420), road, 22.0)
	L.draw_line(Vector2(430, 0), Vector2(430, 420), road, 18.0)
	L.draw_line(Vector2(470, 420), Vector2(640, 560), road, 12.0)
	L.draw_line(Vector2(200, 420), Vector2(230, 600), road, 10.0)
	L.draw_line(Vector2(290, 420), Vector2(170, 250), road, 10.0)
	_text(L, Vector2(500, 60), "↑ 往臨渙縣", 13, Color(0.2, 0.15, 0.1, 0.7))
	# 房舍
	R.seed = 9
	for i in range(30):
		var p := Vector2(120 + R.randf() * 640, 300 + R.randf() * 220)
		if p.distance_to(Vector2(p.x, 420)) < 24:
			continue
		_house(L, p, 22 + R.randf() * 14, s)
	# 地點
	for id in LOCS:
		var l: Dictionary = LOCS[id]
		var p: Vector2 = l.pos
		match id:
			"gate":
				for k in range(9):
					var a := k * TAU / 9.0
					L.draw_circle(p + Vector2(cos(a), sin(a)) * 22, 26, c.tree.darkened(0.1 * (k % 3)))
				L.draw_circle(p, 26, c.tree.lightened(0.05))
			"home":
				L.draw_rect(Rect2(p.x - 70, p.y - 50, 140, 100), Color("#cdbf9f"))
				L.draw_rect(Rect2(p.x - 64, p.y - 44, 128, 88), c.ground.lightened(0.15))
				_house(L, p + Vector2(0, -26), 50, s)
				_house(L, p + Vector2(-40, 18), 26, s)
				L.draw_rect(Rect2(p.x + 34, p.y + 14, 26, 20), Color("#7a5a3a"))
				_text(L, p + Vector2(47, 50), "柴房", 11, Color(0.2, 0.15, 0.1, 0.8))
			"smithy":
				_house(L, p, 34, s)
				var glow := 0.5 + sin(gt * 3.0) * 0.2
				L.draw_circle(p + Vector2(18, 10), 8, Color(1.0, 0.5, 0.2, glow))
			"market":
				for k in range(6):
					L.draw_rect(Rect2(p.x - 50 + (k % 3) * 34, p.y - 24 + (k / 3) * 30, 26, 18), Color("#a8643a") if k % 2 == 0 else Color("#4a6a8a"))
			_:
				_house(L, p, 32, s)
	for id in LOCS:
		var l: Dictionary = LOCS[id]
		var p: Vector2 = l.pos
		var hot: bool = id == sel_loc or id == hover_loc
		var lw := font.get_string_size(l.name, HORIZONTAL_ALIGNMENT_LEFT, -1, 15).x
		var r := Rect2(p.x - lw / 2.0 - 8, p.y + 30, lw + 16, 24)
		L.draw_rect(r, Color(0.08, 0.06, 0.05, 0.85 if hot else 0.65))
		if hot:
			L.draw_rect(r, Color("#f0d79a"), false, 2.0)
		_text(L, Vector2(p.x, p.y + 42), l.name, 15, Color("#f0d79a") if hot else Color("#efe6d4"))
	if s == "winter":
		R.seed = 3
		for i in range(120):
			var x := fmod(R.randf() * MAPW + sin(gt + i) * 10.0, MAPW)
			var y := fmod(R.randf() * H + gt * (20 + (i % 5) * 6), H)
			L.draw_circle(Vector2(x, y), 1.5 + (i % 3) * 0.6, Color(1, 1, 1, 0.8))
	# 季節色調
	var tint: Color = {"spring": Color(1, 1, 0.9, 0.0), "summer": Color(1, 0.95, 0.7, 0.06), "autumn": Color(1, 0.7, 0.4, 0.08), "winter": Color(0.8, 0.85, 1.0, 0.1)}[s]
	L.draw_rect(Rect2(0, 0, MAPW, H), tint)
	L.draw_rect(Rect2(0, 0, MAPW, 44), Color(0.08, 0.06, 0.05, 0.7))
	_text(L, Vector2(16, 22), "槐里　點地點看能做什麼；每件事都會花掉幾天，日子不等人。", 14, Color("#efe6d4"), HORIZONTAL_ALIGNMENT_LEFT)

func _house(L: CanvasItem, p: Vector2, w: float, s: String) -> void:
	L.draw_rect(Rect2(p.x - w / 2.0, p.y - w * 0.3, w, w * 0.6), Color("#d9ccb0"))
	var roof := Color("#4a5052") if s != "winter" else Color("#eef0f2")
	L.draw_colored_polygon(PackedVector2Array([Vector2(p.x - w * 0.62, p.y - w * 0.25), Vector2(p.x, p.y - w * 0.62), Vector2(p.x + w * 0.62, p.y - w * 0.25)]), roof)

func _text(L: CanvasItem, pos: Vector2, t: String, size_px: int, col: Color, align := HORIZONTAL_ALIGNMENT_CENTER) -> void:
	var w := 900.0
	var x := pos.x - w / 2.0
	if align == HORIZONTAL_ALIGNMENT_LEFT:
		x = pos.x
		w = -1.0
	L.draw_string(font, Vector2(x, pos.y + size_px * 0.36), t, align, w, size_px, col)

# ============================================================
# 繪圖：對話場景與立繪
# ============================================================
func _draw_dialogue(L: Control) -> void:
	var s := season(day)
	var night := dlg_night
	var top := Color("#8fb4cf")
	var bot := Color("#ece4c8")
	if s == "autumn":
		top = Color("#c9a27a")
		bot = Color("#f0d6a8")
	elif s == "winter":
		top = Color("#a8b4c0")
		bot = Color("#e4e8ec")
	if night:
		top = Color("#0e1424")
		bot = Color("#2a3448")
	_vgrad(L, Rect2(0, 0, W, 420), top, bot)
	var gcol: Color = _season_cols(s).ground
	if night:
		gcol = gcol.darkened(0.6)
	_vgrad(L, Rect2(0, 420, W, H - 420), gcol, gcol.darkened(0.35))
	match dlg_scene:
		"yard", "shed":
			L.draw_rect(Rect2(0, 340, W, 80), Color("#cdbf9f").darkened(0.6 if night else 0.0))
			L.draw_rect(Rect2(0, 332, W, 10), Color("#4a4f52").darkened(0.5 if night else 0.0))
			if dlg_scene == "shed":
				L.draw_rect(Rect2(820, 250, 320, 200), Color("#5a4632").darkened(0.5 if night else 0.0))
				L.draw_colored_polygon(PackedVector2Array([Vector2(800, 250), Vector2(980, 190), Vector2(1160, 250)]), Color("#3a3430").darkened(0.4 if night else 0.0))
				for i in range(12):
					L.draw_rect(Rect2(850 + (i % 6) * 44, 400 - (i / 6) * 26, 40, 22), Color("#7a5a3a").darkened(0.5 if night else 0.0))
		"gate":
			_vgrad(L, Rect2(560, 120, 60, 320), Color("#5a4632"), Color("#3a2c1e"))
			var leaf: Color = _season_cols(s).tree
			var R := RandomNumberGenerator.new()
			R.seed = 4
			for i in range(30):
				var a := R.randf() * TAU
				var r := R.randf() * 220.0
				L.draw_circle(Vector2(590 + cos(a) * r * 1.4, 130 + sin(a) * r * 0.45), 50 + R.randf() * 30, leaf.darkened(R.randf() * 0.3))
		"smithy":
			L.draw_rect(Rect2(140, 200, 1000, 240), Color("#3a302a"))
			var glow := 0.6 + sin(gt * 4.0) * 0.15
			L.draw_circle(Vector2(900, 380), 90, Color(1.0, 0.45, 0.15, 0.25 * glow))
			L.draw_circle(Vector2(900, 380), 40, Color(1.0, 0.65, 0.3, 0.6 * glow))
			L.draw_rect(Rect2(700, 400, 70, 40), Color("#2a2622"))
		"tea":
			L.draw_rect(Rect2(100, 230, 1080, 210), Color("#6a4a32"))
			for i in range(4):
				L.draw_rect(Rect2(170 + i * 260, 400, 160, 14), Color("#3a2a1c"))
			L.draw_rect(Rect2(560, 300, 160, 70), Color("#8a2a22"))
		"school":
			L.draw_rect(Rect2(120, 220, 1040, 220), Color("#d8ccb0"))
			L.draw_rect(Rect2(520, 250, 240, 120), Color("#f4ecd8"))
			for i in range(4):
				L.draw_line(Vector2(560 + i * 50, 265), Vector2(560 + i * 50, 355), Color("#3a3028"), 3.0)
		"market":
			for i in range(5):
				var x := 100 + i * 230
				L.draw_rect(Rect2(x, 330, 180, 90), Color("#a8643a") if i % 2 == 0 else Color("#4a6a8a"))
				L.draw_colored_polygon(PackedVector2Array([Vector2(x - 10, 330), Vector2(x + 90, 290), Vector2(x + 190, 330)]), Color("#e8dcc4"))
	if s == "winter" or night:
		var R2 := RandomNumberGenerator.new()
		R2.seed = 8
		for i in range(90):
			var x := fmod(R2.randf() * W + sin(gt * 0.7 + i) * 14.0, W)
			var y := fmod(R2.randf() * H + gt * (30 + (i % 4) * 10), H)
			L.draw_circle(Vector2(x, y), 1.6 + (i % 3) * 0.7, Color(1, 1, 1, 0.75 if s == "winter" else 0.0))
	# 立繪：主角在左，其他人在右
	var right: Array = cast.filter(func(w): return w != "player")
	if cast.has("player"):
		_figure(L, "player", Vector2(300, 600), speaker_now == "player")
	for i in range(right.size()):
		var who: String = right[right.size() - 1 - i]
		_figure(L, who, Vector2(960 - i * 190, 600), speaker_now == who)
	if night:
		L.draw_rect(Rect2(0, 0, W, H), Color(0.05, 0.07, 0.15, 0.25))
		var lamp := Vector2(240, 470)
		for k in range(6):
			L.draw_circle(lamp, 160.0 - k * 24.0, Color(1.0, 0.75, 0.4, 0.035))

func _figure(L: CanvasItem, who: String, foot: Vector2, active: bool) -> void:
	var d: Dictionary
	if who == "player":
		var f: bool = S.player_gender == "female"
		d = {"robe": "#c99aa0" if f else "#c9b48a", "robe2": "#7a5056" if f else "#7a6648", "hair": "twin" if f else "bun", "skin": "#ecd0ae", "kid": 0.66}
	elif SPEAKERS.has(who):
		d = SPEAKERS[who]
	else:
		return
	var sc: float = float(d.get("kid", 1.0)) * float(d.get("big", 1.0)) * 1.9
	var dim := 1.0 if active else 0.55
	var robe := Color(d.robe) * Color(dim, dim, dim)
	var robe2 := Color(d.robe2) * Color(dim, dim, dim)
	var skin := Color(d.skin) * Color(dim, dim, dim)
	var hair := Color("#1a1512") * Color(dim, dim, dim)
	var bob := sin(gt * 2.0 + foot.x) * 2.0 + (-4.0 if active else 0.0)
	var t := Transform2D(0.0, Vector2(sc, sc), 0.0, foot + Vector2(0, bob))
	L.draw_set_transform_matrix(t)
	L.draw_colored_polygon(_ellipse(Vector2(0, 2), 44, 10), Color(0, 0, 0, 0.25))
	var body := PackedVector2Array([Vector2(-24, -118), Vector2(24, -118), Vector2(40, 0), Vector2(-40, 0)])
	L.draw_colored_polygon(body, robe)
	L.draw_colored_polygon(PackedVector2Array([Vector2(0, -118), Vector2(24, -118), Vector2(40, 0), Vector2(6, 0)]), robe2)
	if d.get("apron", false):
		L.draw_colored_polygon(PackedVector2Array([Vector2(-18, -84), Vector2(18, -84), Vector2(24, -10), Vector2(-24, -10)]), Color("#5a3a22") * Color(dim, dim, dim))
	if d.get("fur", false):
		L.draw_colored_polygon(_ellipse(Vector2(0, -116), 34, 10), Color("#c8b898") * Color(dim, dim, dim))
	L.draw_rect(Rect2(-26, -76, 52, 7), Color("#a8412f") * Color(dim, dim, dim))
	L.draw_colored_polygon(PackedVector2Array([Vector2(-24, -116), Vector2(-36, -60), Vector2(-28, -58)]), robe2)
	L.draw_colored_polygon(PackedVector2Array([Vector2(24, -116), Vector2(36, -60), Vector2(28, -58)]), robe2)
	L.draw_rect(Rect2(-6, -132, 12, 16), skin)
	var hc := Vector2(0, -148)
	L.draw_circle(hc, 20, skin)
	L.draw_rect(Rect2(-9, -150, 5, 2.5), hair)
	L.draw_rect(Rect2(5, -150, 5, 2.5), hair)
	match d.get("hair", "bun"):
		"bun":
			L.draw_colored_polygon(_arc_poly(hc + Vector2(0, -4), 21, PI, TAU), hair)
			L.draw_circle(hc + Vector2(0, -26), 9, hair)
		"bun_f":
			L.draw_colored_polygon(_arc_poly(hc + Vector2(0, -4), 21, PI * 0.95, TAU + 0.05), hair)
			L.draw_circle(hc + Vector2(-6, -24), 10, hair)
			L.draw_line(hc + Vector2(-18, -26), hc + Vector2(8, -22), Color("#d0a24c") * Color(dim, dim, dim), 2.0)
		"twin":
			L.draw_colored_polygon(_arc_poly(hc + Vector2(0, -4), 21, PI, TAU), hair)
			L.draw_circle(hc + Vector2(-16, -18), 8, hair)
			L.draw_circle(hc + Vector2(16, -18), 8, hair)
		"messy":
			L.draw_colored_polygon(_arc_poly(hc + Vector2(0, -4), 23, PI * 0.95, TAU + 0.05), hair)
			for k in range(6):
				var a := PI * (1.05 + k * 0.18)
				L.draw_line(hc + Vector2(cos(a), sin(a)) * 18.0, hc + Vector2(cos(a), sin(a)) * 30.0, hair, 5.0)
			L.draw_circle(hc + Vector2(8, 6), 3, Color("#6a5034") * Color(dim, dim, dim))
		"band":
			L.draw_colored_polygon(_arc_poly(hc + Vector2(0, -4), 21, PI, TAU), hair)
			L.draw_rect(Rect2(-21, -160, 42, 5), Color("#7a2c22") * Color(dim, dim, dim))
			L.draw_line(hc + Vector2(-8, 8), hc + Vector2(6, 16), Color("#6a3a2a") * Color(dim, dim, dim), 2.0)
		"cap":
			L.draw_colored_polygon(_arc_poly(hc + Vector2(0, -4), 21, PI, TAU), hair)
			L.draw_rect(Rect2(-16, -178, 32, 14), Color("#2a2a2e") * Color(dim, dim, dim))
		"braid":
			L.draw_colored_polygon(_arc_poly(hc + Vector2(0, -4), 21, PI, TAU), hair)
			for k in range(4):
				L.draw_circle(hc + Vector2(-18, 6 + k * 10), 5, hair)
	L.draw_set_transform_matrix(Transform2D.IDENTITY)

func _draw_overlay(L: Control) -> void:
	var k := gt - toast_t
	if k < 3.5 and toast_text != "":
		var a := minf(1.0, (3.5 - k) / 0.5)
		var w := font.get_string_size(toast_text, HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x + 40
		var r := Rect2(W / 2.0 - w / 2.0, 56, w, 36)
		if battle != null:
			r.position.y = 110
		L.draw_rect(r, Color(0.08, 0.06, 0.05, 0.88 * a))
		L.draw_rect(r, Color(0.78, 0.67, 0.47, 0.5 * a), false, 1.0)
		_text(L, r.get_center(), toast_text, 16, Color(0.94, 0.88, 0.74, a))
	if in_dialogue and waiting == "line" and battle == null:
		_text(L, Vector2(1120, 770), "▼ 點擊或 Enter 繼續", 12, Color(0.8, 0.75, 0.65, 0.5 + sin(gt * 4.0) * 0.3))

func _vgrad(L: CanvasItem, rect: Rect2, a: Color, b: Color) -> void:
	L.draw_polygon(PackedVector2Array([rect.position, Vector2(rect.end.x, rect.position.y), rect.end, Vector2(rect.position.x, rect.end.y)]),
		PackedColorArray([a, a, b, b]))

func _ellipse(c: Vector2, rx: float, ry: float, n := 28) -> PackedVector2Array:
	var p := PackedVector2Array()
	for i in range(n):
		var a := TAU * i / n
		p.append(c + Vector2(cos(a) * rx, sin(a) * ry))
	return p

func _arc_poly(c: Vector2, r: float, a0: float, a1: float, n := 14) -> PackedVector2Array:
	var p := PackedVector2Array([c])
	for i in range(n + 1):
		var a := lerpf(a0, a1, float(i) / n)
		p.append(c + Vector2(cos(a), sin(a)) * r)
	return p

# ============================================================
# 章末
# ============================================================
func _show_end() -> void:
	_show_map(false)
	waiting = "end"
	var box := PanelContainer.new()
	box.position = Vector2(240, 90)
	box.size = Vector2(800, 620)
	box.add_theme_stylebox_override("panel", _style(Color("#1d1813"), Color("#8a7350"), 10))
	add_child(box)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 8)
	box.add_child(v)
	v.add_child(_label("第一章　柴房裡的人　完", 26, Color("#f0d79a")))
	var dom := _dominant()
	var tl: Array = []
	for k in TRAITS:
		var tv: int = S.get("trait_" + k, 0)
		if tv != 0:
			tl.append("%s %d" % [TRAITS[k][1 if tv > 0 else 0], absi(tv)])
	var shed := "沒有發現油布包。"
	if S.get("flag_found_oilcloth", false):
		shed = "油布包與狼頭銅牌在你手裡。"
	elif S.get("flag_called_constable", false):
		shed = "柴房裡的人被官差帶走，死在雪地裡。"
	var body := "性格：%s\n力量 %d　敏捷 %d　根骨 %d　意志 %d　文墨 %d　江湖閱歷 %d\n桑梓拳第 %d 層　打架勝 %d・負 %d・平 %d　招架 %d 次\n石頭：好感 %d、敬重 %d　老韓好感 %d\n柴房：%s\n江湖錄：%d 筆\n%s" % [
		"、".join(tl) if not tl.is_empty() else "尚無偏向", S.stat_liliang, S.stat_minjie, S.stat_gengu_hou, S.stat_yizhi, S.skill_wenmo, S.stat_jianghu,
		S.ma_sang_zi_quan_layer, fights.win, fights.lose, fights.draw, parry_total, S.aff_shi_tou, S.res_shi_tou, S.aff_han_jin, shed, journal.size(),
		"\n".join(journal.map(func(j): return "・" + JOURNAL[j]))]
	v.add_child(_label(body, 15, Color("#e8dcc4")))
	v.add_child(_label("下一章（十歲・槐樹下）：宗門擇徒、石頭線收尾、布商打聽受傷的胡人。這個切片到此為止。", 13, Color("#a89b85")))
	v.add_child(_button("從頭再玩", func(): get_tree().reload_current_scene()))
