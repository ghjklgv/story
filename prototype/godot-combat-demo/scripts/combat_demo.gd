extends Control

# ============================================================
#  江湖戰鬥系統原型 Demo（Godot 4）
#  依 design/combat.md 核心循環建構・零外部美術素材
# ============================================================

const COL_BG := Color("#131210")
const COL_PANEL := Color("#1c1916")
const COL_CARD := Color("#25211d")
const COL_CARD_HOVER := Color("#302a24")
const COL_BORDER := Color("#3d352d")
const COL_GOLD := Color("#b89252")
const COL_MOMENTUM := Color("#e5b95c")
const COL_TEXT := Color("#efe7d8")
const COL_MUTED := Color("#a69986")
const COL_YANG := Color("#e07a3b")
const COL_YIN := Color("#5ea6d8")
const COL_OUTER := Color("#b8a894")
const COL_HP := Color("#c4453d")
const COL_MP := Color("#417da8")
const COL_STAGGER := Color("#d9a441")
const COL_BREAK := Color("#e65c4f")
const COL_GREEN := Color("#69a672")
const COL_PURPLE := Color("#a774d4")
const COL_CINNABAR := Color("#b5382e")

const DIST_NAMES := ["貼身（拳掌指優勢）", "中距（刀劍腿優勢）", "遠距（槍棍暗器優勢）"]
const DIST_SHORT := ["貼身", "中距", "遠距"]
const WEAPON_BEST_DIST := {
	"拳": 0, "掌": 0, "指": 0,
	"刀": 1, "劍": 1, "腿": 1,
	"槍": 2, "棍": 2, "暗器": 2
}

var SKILLS: Dictionary = {
	"fengzi_dao": {
		"id": "fengzi_dao", "name": "烽子刀", "tier": "黃", "weapon": "刀", "elem": "outer",
		"mp": 0, "mom_cost": 0, "mom_gain": 26, "power": 1.0, "stagger": 26, "range": "melee",
		"tags": ["interrupt_charge"],
		"desc": "【純外功】普攻回氣勢；對蓄力敵人拆招成功，威力+25%並打斷蓄力。"
	},
	"biancheng_dao": {
		"id": "biancheng_dao", "name": "邊城刀法", "tier": "玄", "weapon": "刀", "elem": "yang",
		"mp": 18, "mom_cost": 20, "mom_gain": 0, "power": 1.45, "stagger": 32, "range": "melee",
		"tags": ["counter_stance"],
		"desc": "陽剛二式；出招後自身帶反擊架勢，適合疊破綻倍率。"
	},
	"hutian_bayue": {
		"id": "hutian_bayue", "name": "胡天八月", "tier": "地", "weapon": "刀", "elem": "yang",
		"mp": 30, "mom_cost": 40, "mom_gain": 0, "power": 1.55, "stagger": 24, "range": "front_aoe",
		"tags": ["break_finisher"],
		"desc": "陽剛三式；橫掃敵方全體前排，對破綻目標額外 +25% 傷。"
	},
	"changhe_luori": {
		"id": "changhe_luori", "name": "長河落日", "tier": "天", "weapon": "刀", "elem": "yang",
		"mp": 48, "mom_cost": 65, "mom_gain": 0, "power": 2.75, "stagger": 45, "range": "melee",
		"once": true, "tags": ["break_finisher", "ignore_guard"],
		"desc": "鎮派絕式（每場一次）；無視格擋，破綻收割一擊定勝負！"
	},
	"fuhu_quan": {
		"id": "fuhu_quan", "name": "伏虎羅漢拳", "tier": "黃", "weapon": "拳", "elem": "yang",
		"mp": 0, "mom_cost": 0, "mom_gain": 26, "power": 0.95, "stagger": 24, "range": "melee",
		"tags": [],
		"desc": "陽剛普攻；穩紮穩打累積氣勢與動搖。"
	},
	"dabei_zhang": {
		"id": "dabei_zhang", "name": "大悲救苦掌", "tier": "玄", "weapon": "掌", "elem": "yang",
		"mp": 16, "mom_cost": 15, "mom_gain": 10, "power": 0.9, "stagger": 20, "range": "self_guard_back",
		"tags": ["protect_back"],
		"desc": "陽剛二式；替後排隊友承傷減免，敵人切後排時觸發「拆招成功」！"
	},
	"jingang_numu": {
		"id": "jingang_numu", "name": "金剛怒目拳", "tier": "地", "weapon": "拳", "elem": "yang",
		"mp": 26, "mom_cost": 35, "mom_gain": 0, "power": 1.75, "stagger": 42, "range": "melee",
		"tags": ["break_guard", "ignore_guard"],
		"desc": "陽剛三式；無視防禦與格擋，專破敵方「架招反擊」意圖！"
	},
	"kuixin_jian": {
		"id": "kuixin_jian", "name": "窺心劍", "tier": "黃", "weapon": "劍", "elem": "yin",
		"mp": 0, "mom_cost": 0, "mom_gain": 26, "power": 0.9, "stagger": 22, "range": "ranged",
		"tags": ["reveal"],
		"desc": "陰柔普攻（可打後排）；識破目標「？」隱藏意圖並揭露一項弱點！"
	},
	"luowang_zhang": {
		"id": "luowang_zhang", "name": "羅網掌", "tier": "黃", "weapon": "掌", "elem": "yin",
		"mp": 15, "mom_cost": 15, "mom_gain": 0, "power": 1.05, "stagger": 32, "range": "ranged",
		"tags": ["interrupt_poison", "root"],
		"desc": "陰柔二式（可打後排）；打斷「施毒／暗算」並定身 1 回合。"
	},
	"boxian_zhi": {
		"id": "boxian_zhi", "name": "撥弦指", "tier": "玄", "weapon": "指", "elem": "yin",
		"mp": 20, "mom_cost": 25, "mom_gain": 0, "power": 1.4, "stagger": 34, "range": "ranged",
		"tags": ["pierce"],
		"desc": "陰柔二式；指風越過前排直擊後排，延後目標行動軸。"
	},
	"chengxi_quan": {
		"id": "chengxi_quan", "name": "乘隙拳", "tier": "地", "weapon": "拳", "elem": "yin",
		"mp": 24, "mom_cost": 35, "mom_gain": 0, "power": 1.55, "stagger": 28, "range": "ranged",
		"tags": ["break_finisher"],
		"desc": "陰柔三式；對破綻目標威力 +45%，承接陽剛招式觸發「陰陽震盪」！"
	},
	"dianxing_zhi": {
		"id": "dianxing_zhi", "name": "點星指", "tier": "黃", "weapon": "指", "elem": "dynamic",
		"mp": 0, "mom_cost": 0, "mom_gain": 28, "power": 1.0, "stagger": 26, "range": "duel",
		"tags": ["interrupt_poison"],
		"desc": "【貼身優勢】隨心法陰陽屬性而變；累積氣勢，破敵方蓄勢。"
	},
	"longtou_jian": {
		"id": "longtou_jian", "name": "隴頭劍", "tier": "黃", "weapon": "劍", "elem": "outer",
		"mp": 10, "mom_cost": 15, "mom_gain": 12, "power": 1.25, "stagger": 28, "range": "duel",
		"tags": ["break_guard", "ignore_guard"],
		"desc": "【中距優勢・純外功】破架招反擊，命中高且穩疊動搖。"
	},
	"baicao_qiang": {
		"id": "baicao_qiang", "name": "白草槍", "tier": "玄", "weapon": "槍", "elem": "yang",
		"mp": 16, "mom_cost": 20, "mom_gain": 0, "power": 1.35, "stagger": 38, "range": "duel",
		"tags": ["interrupt_charge"],
		"desc": "【遠距優勢・陽剛】遠距壓制，可打斷敵方「蓄力重斬」！"
	},
	"feishuang_zhang": {
		"id": "feishuang_zhang", "name": "飛霜掌", "tier": "地", "weapon": "掌", "elem": "yin",
		"mp": 24, "mom_cost": 35, "mom_gain": 0, "power": 1.65, "stagger": 36, "range": "duel",
		"tags": ["freeze", "break_finisher"],
		"desc": "【貼身優勢・陰柔】寒勁入體並延後行動軸；接陽招觸發陰陽震盪！"
	},
	"duel_changhe": {
		"id": "duel_changhe", "name": "長河落日", "tier": "天", "weapon": "刀", "elem": "yang",
		"mp": 42, "mom_cost": 60, "mom_gain": 0, "power": 2.65, "stagger": 45, "range": "duel",
		"once": true, "tags": ["break_finisher", "ignore_guard"],
		"desc": "【中距優勢・陽剛絕式】每場一次，破綻高倍率一擊收割！"
	}
}

var INTENTS: Dictionary = {
	"charge": {"type": "charge", "label": "【蓄力重劈】", "dmg_mult": 1.75, "color": COL_YANG},
	"counter": {"type": "counter", "label": "【架招反擊】", "dmg_mult": 0.9, "color": COL_STAGGER},
	"backdive": {"type": "backdive", "label": "【切後排】", "dmg_mult": 1.35, "color": COL_BREAK},
	"poison": {"type": "poison", "label": "【施放枯榮散】", "dmg_mult": 0.85, "color": COL_PURPLE},
	"strike": {"type": "strike", "label": "【猛擊前排】", "dmg_mult": 1.05, "color": COL_MUTED}
}

# 戰鬥狀態
var mode: String = "team"
var turn_count: int = 1
var speed_mult: float = 1.0
var ally_auto_ai: bool = false
var potions: int = 3
var units: Array = []
var active_unit_id: String = ""
var selected_skill_id: String = ""
var phase: String = "IDLE"
var duel_distance: int = 1
var formation_broken: bool = false
var used_ultimates: Dictionary = {}
var battle_gen: int = 0

var momentum_state: Dictionary = {
	"active": false,
	"chain_count": 0,
	"last_element": "",
	"target_id": "",
	"bonus_dmg_pct": 0,
	"duel_double": false
}

# UI 節點參考
var btn_mode_team: Button
var btn_mode_duel: Button
var btn_ally_ai: Button
var btn_speed: Button
var timeline_box: HBoxContainer
var turn_label: Label
var stage_banner_box: HBoxContainer
var duel_track_box: HBoxContainer
var arena_box: HBoxContainer
var actor_title_label: Label
var action_hint_label: Label
var action_tabs_box: HBoxContainer
var skills_grid: GridContainer
var log_rich: RichTextLabel
var potions_label: Label
var float_layer: Control
var modal_backdrop: ColorRect
var modal_content_box: VBoxContainer
var unit_card_nodes: Dictionary = {}


func _ready() -> void:
	randomize()
	_setup_theme()
	_build_ui()
	init_battle("team")


func _setup_theme() -> void:
	var th := Theme.new()
	var sys_font := SystemFont.new()
	sys_font.font_names = PackedStringArray([
		"PingFang TC", "Hiragino Sans CNS", "Songti TC", "Heiti TC", "Microsoft JhengHei", "Noto Sans CJK TC"
	])
	th.default_font = sys_font
	th.default_font_size = 14
	th.set_color("font_color", "Label", COL_TEXT)
	th.set_color("font_color", "Button", COL_TEXT)
	self.theme = th


func _make_style(bg: Color, border: Color = COL_BORDER, border_w: int = 1, radius: int = 7, pad: int = 10) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(border_w)
	sb.set_corner_radius_all(radius)
	sb.content_margin_left = pad
	sb.content_margin_right = pad
	sb.content_margin_top = pad - 2
	sb.content_margin_bottom = pad - 2
	return sb


func _style_button(btn: Button, bg: Color = COL_CARD, border: Color = COL_BORDER, text_col: Color = COL_TEXT) -> void:
	btn.add_theme_stylebox_override("normal", _make_style(bg, border, 1, 6, 8))
	btn.add_theme_stylebox_override("hover", _make_style(bg.lightened(0.08), COL_GOLD, 1, 6, 8))
	btn.add_theme_stylebox_override("pressed", _make_style(bg.darkened(0.08), COL_MOMENTUM, 2, 6, 8))
	btn.add_theme_stylebox_override("disabled", _make_style(bg.darkened(0.2), COL_BORDER.darkened(0.2), 1, 6, 8))
	btn.add_theme_color_override("font_color", text_col)
	btn.add_theme_color_override("font_hover_color", Color("#fff4dc"))
	btn.add_theme_color_override("font_disabled_color", COL_MUTED.darkened(0.3))


func _build_ui() -> void:
	var bg := ColorRect.new()
	bg.color = COL_BG
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)

	var root_vbox := VBoxContainer.new()
	root_vbox.set_anchors_preset(Control.PRESET_FULL_RECT)
	root_vbox.add_theme_constant_override("separation", 0)
	add_child(root_vbox)

	# 1. Header
	var header_panel := PanelContainer.new()
	header_panel.add_theme_stylebox_override("panel", _make_style(Color("#181613"), COL_BORDER, 1, 0, 10))
	root_vbox.add_child(header_panel)

	var header_hbox := HBoxContainer.new()
	header_hbox.add_theme_constant_override("separation", 10)
	header_panel.add_child(header_hbox)

	var seal := PanelContainer.new()
	seal.add_theme_stylebox_override("panel", _make_style(COL_CINNABAR, Color(1, 1, 1, 0.25), 1, 4, 6))
	var seal_lbl := Label.new()
	seal_lbl.text = "武"
	seal_lbl.add_theme_font_size_override("font_size", 16)
	seal.add_child(seal_lbl)
	header_hbox.add_child(seal)

	var title_vbox := VBoxContainer.new()
	title_vbox.add_theme_constant_override("separation", 0)
	var h1 := Label.new()
	h1.text = "江湖戰鬥系統原型 Demo（Godot 4）"
	h1.add_theme_font_size_override("font_size", 16)
	var sub := Label.new()
	sub.text = "依 design/combat.md 核心循環建構・無立繪抽象原型"
	sub.add_theme_font_size_override("font_size", 11)
	sub.add_theme_color_override("font_color", COL_MUTED)
	title_vbox.add_child(h1)
	title_vbox.add_child(sub)
	header_hbox.add_child(title_vbox)

	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header_hbox.add_child(spacer)

	btn_mode_team = Button.new()
	btn_mode_team.text = "隊伍戰（3v3 前後排＋破陣）"
	btn_mode_team.pressed.connect(func(): init_battle("team"))
	header_hbox.add_child(btn_mode_team)

	btn_mode_duel = Button.new()
	btn_mode_duel.text = "決鬥（1v1 三段身位）"
	btn_mode_duel.pressed.connect(func(): init_battle("duel"))
	header_hbox.add_child(btn_mode_duel)

	btn_ally_ai = Button.new()
	btn_ally_ai.text = "隊友：全手動"
	btn_ally_ai.pressed.connect(_toggle_ally_ai)
	_style_button(btn_ally_ai)
	header_hbox.add_child(btn_ally_ai)

	btn_speed = Button.new()
	btn_speed.text = "速度：1x"
	btn_speed.pressed.connect(_toggle_speed)
	_style_button(btn_speed)
	header_hbox.add_child(btn_speed)

	var btn_restart := Button.new()
	btn_restart.text = "↺ 重新開戰"
	btn_restart.pressed.connect(func(): init_battle(mode))
	_style_button(btn_restart)
	header_hbox.add_child(btn_restart)

	# 2. Timeline Bar
	var tl_panel := PanelContainer.new()
	tl_panel.add_theme_stylebox_override("panel", _make_style(COL_PANEL, COL_BORDER, 1, 0, 8))
	root_vbox.add_child(tl_panel)

	var tl_hbox := HBoxContainer.new()
	tl_hbox.add_theme_constant_override("separation", 10)
	tl_panel.add_child(tl_hbox)

	var tl_title := Label.new()
	tl_title.text = "行動順序軸 |"
	tl_title.add_theme_color_override("font_color", COL_MUTED)
	tl_title.add_theme_font_size_override("font_size", 12)
	tl_hbox.add_child(tl_title)

	timeline_box = HBoxContainer.new()
	timeline_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	timeline_box.add_theme_constant_override("separation", 6)
	tl_hbox.add_child(timeline_box)

	turn_label = Label.new()
	turn_label.text = "第 1 回合"
	turn_label.add_theme_color_override("font_color", COL_MUTED)
	turn_label.add_theme_font_size_override("font_size", 12)
	tl_hbox.add_child(turn_label)

	# 3. Main Content Area (Left: Stage + Command Deck | Right: Log + Guide)
	var body_margin := MarginContainer.new()
	body_margin.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body_margin.add_theme_constant_override("margin_left", 14)
	body_margin.add_theme_constant_override("margin_right", 14)
	body_margin.add_theme_constant_override("margin_top", 12)
	body_margin.add_theme_constant_override("margin_bottom", 12)
	root_vbox.add_child(body_margin)

	var main_hbox := HBoxContainer.new()
	main_hbox.add_theme_constant_override("separation", 12)
	body_margin.add_child(main_hbox)

	# Left Column
	var left_vbox := VBoxContainer.new()
	left_vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left_vbox.size_flags_stretch_ratio = 3.2
	left_vbox.add_theme_constant_override("separation", 10)
	main_hbox.add_child(left_vbox)

	# Stage Panel
	var stage_panel := PanelContainer.new()
	stage_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	stage_panel.size_flags_stretch_ratio = 1.6
	stage_panel.add_theme_stylebox_override("panel", _make_style(Color("#191613"), COL_BORDER, 1, 8, 12))
	left_vbox.add_child(stage_panel)

	var stage_vbox := VBoxContainer.new()
	stage_vbox.add_theme_constant_override("separation", 8)
	stage_panel.add_child(stage_vbox)

	stage_banner_box = HBoxContainer.new()
	stage_banner_box.add_theme_constant_override("separation", 8)
	stage_vbox.add_child(stage_banner_box)

	duel_track_box = HBoxContainer.new()
	duel_track_box.alignment = BoxContainer.ALIGNMENT_CENTER
	duel_track_box.add_theme_constant_override("separation", 12)
	duel_track_box.visible = false
	stage_vbox.add_child(duel_track_box)

	arena_box = HBoxContainer.new()
	arena_box.size_flags_vertical = Control.SIZE_EXPAND_FILL
	arena_box.add_theme_constant_override("separation", 10)
	stage_vbox.add_child(arena_box)

	# Command Deck Panel
	var deck_panel := PanelContainer.new()
	deck_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	deck_panel.size_flags_stretch_ratio = 1.05
	deck_panel.add_theme_stylebox_override("panel", _make_style(COL_PANEL, COL_BORDER, 1, 8, 12))
	left_vbox.add_child(deck_panel)

	var deck_vbox := VBoxContainer.new()
	deck_vbox.add_theme_constant_override("separation", 8)
	deck_panel.add_child(deck_vbox)

	var deck_head := HBoxContainer.new()
	actor_title_label = Label.new()
	actor_title_label.add_theme_font_size_override("font_size", 15)
	actor_title_label.add_theme_color_override("font_color", Color("#f6e7c8"))
	deck_head.add_child(actor_title_label)

	var dh_spacer := Control.new()
	dh_spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	deck_head.add_child(dh_spacer)

	action_hint_label = Label.new()
	action_hint_label.add_theme_font_size_override("font_size", 12)
	action_hint_label.add_theme_color_override("font_color", COL_MOMENTUM)
	deck_head.add_child(action_hint_label)
	deck_vbox.add_child(deck_head)

	action_tabs_box = HBoxContainer.new()
	action_tabs_box.add_theme_constant_override("separation", 6)
	deck_vbox.add_child(action_tabs_box)

	var skill_scroll := ScrollContainer.new()
	skill_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	deck_vbox.add_child(skill_scroll)

	skills_grid = GridContainer.new()
	skills_grid.columns = 4
	skills_grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	skills_grid.add_theme_constant_override("h_separation", 8)
	skills_grid.add_theme_constant_override("v_separation", 8)
	skill_scroll.add_child(skills_grid)

	# Right Sidebar
	var right_vbox := VBoxContainer.new()
	right_vbox.custom_minimum_size = Vector2(310, 0)
	right_vbox.size_flags_horizontal = Control.SIZE_FILL
	right_vbox.add_theme_constant_override("separation", 10)
	main_hbox.add_child(right_vbox)

	var log_panel := PanelContainer.new()
	log_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	log_panel.size_flags_stretch_ratio = 1.5
	log_panel.add_theme_stylebox_override("panel", _make_style(COL_PANEL, COL_BORDER, 1, 8, 10))
	right_vbox.add_child(log_panel)

	var log_vbox := VBoxContainer.new()
	log_vbox.add_theme_constant_override("separation", 6)
	log_panel.add_child(log_vbox)

	var log_head := HBoxContainer.new()
	var log_lbl := Label.new()
	log_lbl.text = "戰報紀錄"
	log_lbl.add_theme_color_override("font_color", Color("#e6d6bc"))
	log_head.add_child(log_lbl)
	var ls := Control.new()
	ls.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	log_head.add_child(ls)
	potions_label = Label.new()
	potions_label.text = "金創丹 ×3"
	potions_label.add_theme_font_size_override("font_size", 12)
	potions_label.add_theme_color_override("font_color", COL_MUTED)
	log_head.add_child(potions_label)
	log_vbox.add_child(log_head)

	log_rich = RichTextLabel.new()
	log_rich.bbcode_enabled = true
	log_rich.scroll_following = true
	log_rich.size_flags_vertical = Control.SIZE_EXPAND_FILL
	log_rich.add_theme_font_size_override("normal_font_size", 12)
	log_vbox.add_child(log_rich)

	var guide_panel := PanelContainer.new()
	guide_panel.add_theme_stylebox_override("panel", _make_style(COL_PANEL, COL_BORDER, 1, 8, 10))
	right_vbox.add_child(guide_panel)

	var guide_rich := RichTextLabel.new()
	guide_rich.bbcode_enabled = true
	guide_rich.fit_content = true
	guide_rich.add_theme_font_size_override("normal_font_size", 12)
	guide_rich.text = "[color=#e6d6bc]核心循環速查[/color]\n" + \
		"[color=#efe7d8]1. 看破意圖：[/color][color=#a69986]敵人頭頂顯示下動意圖；「？」可用窺心劍識破。[/color]\n" + \
		"[color=#efe7d8]2. 見招拆招：[/color][color=#a69986]蓄力→打斷或架招；架招反擊→破防技；切後排→大悲救苦掌替擋；施毒→羅網掌打斷。[/color]\n" + \
		"[color=#efe7d8]3. 破綻疊倍：[/color][color=#a69986]動搖滿進入破綻，每挨一擊倍率 +0.3x，留地／天品收割。[/color]\n" + \
		"[color=#efe7d8]4. 陰陽震盪：[/color][color=#a69986]乘勢接力時陽↔陰交替打破綻敵人，追加內傷並延後行動軸。[/color]\n" + \
		"[color=#efe7d8]5. 破陣逼降：[/color][color=#a69986]打崩陣眼全員破綻，可發動全隊圍攻或逼降談判。[/color]"
	guide_panel.add_child(guide_rich)

	# 4. Floating VFX Layer
	float_layer = Control.new()
	float_layer.set_anchors_preset(Control.PRESET_FULL_RECT)
	float_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(float_layer)

	# 5. Modal Overlay
	modal_backdrop = ColorRect.new()
	modal_backdrop.color = Color(0.04, 0.035, 0.03, 0.8)
	modal_backdrop.set_anchors_preset(Control.PRESET_FULL_RECT)
	modal_backdrop.visible = false
	add_child(modal_backdrop)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	modal_backdrop.add_child(center)

	var modal_panel := PanelContainer.new()
	modal_panel.custom_minimum_size = Vector2(460, 0)
	modal_panel.add_theme_stylebox_override("panel", _make_style(COL_PANEL, COL_GOLD, 2, 10, 20))
	center.add_child(modal_panel)

	modal_content_box = VBoxContainer.new()
	modal_content_box.add_theme_constant_override("separation", 10)
	modal_panel.add_child(modal_content_box)


# ============================================================
#  初始化戰鬥
# ============================================================
func init_battle(new_mode: String) -> void:
	battle_gen += 1
	mode = new_mode
	turn_count = 1
	potions = 3
	active_unit_id = ""
	selected_skill_id = ""
	phase = "IDLE"
	formation_broken = false
	used_ultimates.clear()
	duel_distance = 1
	momentum_state = {
		"active": false, "chain_count": 0, "last_element": "",
		"target_id": "", "bonus_dmg_pct": 0, "duel_double": false
	}

	_style_button(btn_mode_team, Color("#3a3022") if mode == "team" else COL_CARD, COL_GOLD if mode == "team" else COL_BORDER)
	_style_button(btn_mode_duel, Color("#3a3022") if mode == "duel" else COL_CARD, COL_GOLD if mode == "duel" else COL_BORDER)
	log_rich.clear()
	_close_modal()

	if mode == "team":
		units = [
			_make_unit({
				"id": "p1", "name": "主角（刀客）", "glyph": "刀", "side": "ally", "row": "front",
				"sect": "祁連宗", "elem": "yang", "hp": 360, "mp": 120, "atk": 58, "def": 26, "spd": 106,
				"skills": ["fengzi_dao", "biancheng_dao", "hutian_bayue", "changhe_luori"]
			}),
			_make_unit({
				"id": "p2", "name": "護法僧（拳掌）", "glyph": "禪", "side": "ally", "row": "front",
				"sect": "五台宗", "elem": "yang", "hp": 420, "mp": 110, "atk": 52, "def": 32, "spd": 94,
				"skills": ["fuhu_quan", "dabei_zhang", "jingang_numu"]
			}),
			_make_unit({
				"id": "p3", "name": "謀士（劍指）", "glyph": "策", "side": "ally", "row": "back",
				"sect": "雲夢宗", "elem": "yin", "hp": 280, "mp": 140, "atk": 54, "def": 18, "spd": 115,
				"skills": ["kuixin_jian", "luowang_zhang", "boxian_zhi", "chengxi_quan"]
			}),
			_make_unit({
				"id": "e1", "name": "綠林頭目", "glyph": "魁", "side": "enemy", "row": "front", "is_eye": true,
				"sect": "綠林盟・陣眼", "elem": "yang", "hp": 420, "mp": 100, "atk": 56, "def": 24, "spd": 98,
				"max_stagger": 100,
				"weaknesses": [{"key": "刀", "revealed": true}, {"key": "陰", "revealed": false}],
				"intent_cycle": [
					{"intent": "charge", "hidden": false},
					{"intent": "counter", "hidden": false},
					{"intent": "backdive", "hidden": true}
				]
			}),
			_make_unit({
				"id": "e2", "name": "綠林護衛", "glyph": "盾", "side": "enemy", "row": "front",
				"sect": "綠林盟・前鋒", "elem": "yang", "hp": 250, "mp": 60, "atk": 44, "def": 22, "spd": 88,
				"max_stagger": 70,
				"weaknesses": [{"key": "拳", "revealed": true}, {"key": "陽", "revealed": false}],
				"intent_cycle": [
					{"intent": "counter", "hidden": false},
					{"intent": "strike", "hidden": false}
				]
			}),
			_make_unit({
				"id": "e3", "name": "草澤毒師", "glyph": "毒", "side": "enemy", "row": "back",
				"sect": "綠林盟・後援", "elem": "yin", "hp": 210, "mp": 90, "atk": 46, "def": 14, "spd": 102,
				"max_stagger": 60,
				"weaknesses": [{"key": "指", "revealed": true}, {"key": "劍", "revealed": false}],
				"intent_cycle": [
					{"intent": "poison", "hidden": false},
					{"intent": "backdive", "hidden": false}
				]
			})
		]
		_add_log("system", "【隊伍戰開戰】綠林盟結成「綠林車輪陣」！先看破敵方意圖、見招拆招，擊破陣眼可令全員陷入破綻。")
	else:
		units = [
			_make_unit({
				"id": "p1", "name": "主角（衡山行者）", "glyph": "衡", "side": "ally", "row": "front",
				"sect": "衡山晦明功（可切陰陽）", "elem": "yang", "hp": 380, "mp": 130, "atk": 60, "def": 24, "spd": 108,
				"skills": ["dianxing_zhi", "longtou_jian", "baicao_qiang", "feishuang_zhang", "duel_changhe"]
			}),
			_make_unit({
				"id": "e1", "name": "邊塞刀客（成名境）", "glyph": "煞", "side": "enemy", "row": "front",
				"sect": "成名境刀客・中距優勢", "elem": "yang", "hp": 520, "mp": 120, "atk": 62, "def": 26, "spd": 100,
				"max_stagger": 100,
				"weaknesses": [{"key": "槍", "revealed": true}, {"key": "陰", "revealed": false}],
				"intent_cycle": [
					{"intent": "charge", "hidden": false},
					{"intent": "counter", "hidden": false},
					{"intent": "charge", "hidden": true}
				]
			})
		]
		_add_log("system", "【決鬥開戰】一對一三段身位！目前為「中距」。運功可回內力並切換陽↔陰內力，打出破綻觸發二連招與陰陽震盪！")

	for u in units:
		if u["side"] == "enemy":
			_roll_enemy_intent(u)
		u["gauge"] = (500.0 + u["spd"] * 2.0) if u["side"] == "ally" else (380.0 + u["spd"] * 2.0)

	_advance_turn()


func _make_unit(cfg: Dictionary) -> Dictionary:
	var u: Dictionary = cfg.duplicate(true)
	u["max_hp"] = u["hp"]
	u["max_mp"] = u["mp"]
	u["momentum"] = 25
	u["stagger"] = 0
	if not u.has("max_stagger"):
		u["max_stagger"] = 100
	if not u.has("is_eye"):
		u["is_eye"] = false
	u["broken"] = false
	u["break_mult"] = 1.0
	u["break_turns"] = 0
	u["guarding"] = false
	u["guarding_back"] = false
	u["counter_buff"] = false
	u["shield"] = 0
	u["statuses"] = []
	u["intent_idx"] = 0
	u["current_intent"] = null
	u["intent_revealed"] = false
	u["gauge"] = 0.0
	u["alive"] = true
	return u


func _roll_enemy_intent(enemy: Dictionary) -> void:
	var cycle: Array = enemy["intent_cycle"]
	var spec: Dictionary = cycle[enemy["intent_idx"] % cycle.size()]
	enemy["intent_idx"] += 1
	enemy["current_intent"] = INTENTS[spec["intent"]]
	enemy["intent_revealed"] = not spec["hidden"]


# ============================================================
#  行動順序軸引擎
# ============================================================
func _get_upcoming_timeline(count: int = 8) -> Array:
	var sim: Array = []
	for u in units:
		if u["alive"]:
			sim.append({"id": u["id"], "name": u["name"], "side": u["side"], "spd": float(u["spd"]), "gauge": float(u["gauge"])})
	if sim.is_empty():
		return []

	var result: Array = []
	if momentum_state["active"] and active_unit_id != "":
		var cur := _get_unit(active_unit_id)
		if not cur.is_empty() and cur["alive"]:
			result.append({"id": cur["id"], "name": cur["name"] + "（乘勢）", "side": cur["side"], "is_momentum": true})

	while result.size() < count:
		var best: Dictionary = {}
		var min_ticks: float = 999999.0
		for s in sim:
			var rem: float = maxf(0.0, 1000.0 - s["gauge"])
			var ticks: float = rem / maxf(20.0, s["spd"])
			if ticks < min_ticks:
				min_ticks = ticks
				best = s
		for s in sim:
			s["gauge"] += s["spd"] * min_ticks
		result.append({"id": best["id"], "name": best["name"], "side": best["side"], "is_momentum": false})
		best["gauge"] -= 1000.0
	return result


func _advance_turn() -> void:
	if _check_battle_end():
		return
	var next: Dictionary = {}
	var min_ticks: float = 999999.0
	for u in units:
		if not u["alive"]:
			continue
		var rem: float = maxf(0.0, 1000.0 - u["gauge"])
		var ticks: float = rem / maxf(20.0, float(u["spd"]))
		if ticks < min_ticks:
			min_ticks = ticks
			next = u
	for u in units:
		if u["alive"]:
			u["gauge"] += float(u["spd"]) * min_ticks
	next["gauge"] -= 1000.0
	_start_unit_turn(next)


func _start_unit_turn(unit: Dictionary) -> void:
	var gen := battle_gen
	active_unit_id = unit["id"]
	selected_skill_id = ""
	unit["guarding"] = false
	unit["guarding_back"] = false
	unit["counter_buff"] = false

	# 先檢查定身／凍結再扣狀態回合數
	var stunned_name: String = ""
	for st in unit["statuses"]:
		if st["name"] == "凍結" or st["name"] == "定身打斷":
			stunned_name = st["name"]
			break

	var next_statuses: Array = []
	for st in unit["statuses"]:
		if st["name"] == "中毒":
			var dmg := roundi(float(unit["max_hp"]) * 0.06)
			unit["hp"] = maxi(1, unit["hp"] - dmg)
			_spawn_float(unit["id"], "毒 -%d" % dmg, COL_PURPLE)
			_add_log("enemy", "%s 毒發，損失 %d 點氣血。" % [unit["name"], dmg])
		elif st["name"] == "內傷":
			unit["mp"] = maxi(0, unit["mp"] - 10)
		st["turns"] -= 1
		if st["turns"] > 0:
			next_statuses.append(st)
	unit["statuses"] = next_statuses

	var has_internal: bool = false
	for st in unit["statuses"]:
		if st["name"] == "內傷":
			has_internal = true
	unit["mp"] = mini(unit["max_mp"], unit["mp"] + (4 if has_internal else 10))

	if unit["id"] == "p1":
		turn_count += 1

	# 破綻敵人跳過一回合並重整架勢
	if unit["side"] == "enemy" and unit["broken"]:
		unit["break_turns"] -= 1
		if unit["break_turns"] <= 0:
			unit["broken"] = false
			unit["stagger"] = 0
			unit["break_mult"] = 1.0
			_add_log("system", "%s 從「破綻」中重整架勢，但本回合錯失出手機會。" % unit["name"])
			_spawn_float(unit["id"], "重整架勢", COL_OUTER)
			_roll_enemy_intent(unit)
			_render_all()
			await _wait_sec(0.65)
			if gen == battle_gen:
				_advance_turn()
			return

	if stunned_name != "":
		_add_log("counter", "%s 因「%s」無法行動！" % [unit["name"], stunned_name])
		_spawn_float(unit["id"], stunned_name, COL_YIN)
		_render_all()
		await _wait_sec(0.65)
		if gen == battle_gen:
			_advance_turn()
		return

	if unit["side"] == "ally":
		phase = "PLAYER_TURN"
		_render_all()
		if ally_auto_ai and unit["id"] != "p1":
			await _wait_sec(0.45)
			if gen == battle_gen and phase == "PLAYER_TURN" and active_unit_id == unit["id"]:
				_run_ally_ai(unit)
	else:
		phase = "ENEMY_TURN"
		_render_all()
		await _wait_sec(0.6)
		if gen == battle_gen:
			_execute_enemy_turn(unit)


# ============================================================
#  玩家操作與核心循環
# ============================================================
func _on_skill_pressed(skill_id: String) -> void:
	if phase != "PLAYER_TURN":
		return
	var actor := _get_unit(active_unit_id)
	var skill: Dictionary = SKILLS[skill_id]
	if not _can_use_skill(actor, skill):
		return

	selected_skill_id = skill_id
	if skill["range"] == "self_guard_back" or skill["range"] == "front_aoe":
		_execute_skill(actor, skill, {})
		return

	var valid_targets: Array = []
	for u in units:
		if u["side"] == "enemy" and _is_valid_target(actor, skill, u):
			valid_targets.append(u)
	if valid_targets.size() == 1:
		_execute_skill(actor, skill, valid_targets[0])
		return
	_render_all()


func _on_unit_clicked(unit_id: String) -> void:
	var target := _get_unit(unit_id)
	if target.is_empty() or not target["alive"]:
		return
	if phase == "BATON_PASS" and target["side"] == "ally":
		_pass_baton_to(target)
		return
	if phase == "PLAYER_TURN" and selected_skill_id != "" and target["side"] == "enemy":
		var actor := _get_unit(active_unit_id)
		var skill: Dictionary = SKILLS[selected_skill_id]
		if _is_valid_target(actor, skill, target):
			_execute_skill(actor, skill, target)


func _is_valid_target(_actor: Dictionary, skill: Dictionary, enemy: Dictionary) -> bool:
	if not enemy["alive"] or enemy["side"] != "enemy":
		return false
	if mode == "duel":
		return true
	if skill["range"] == "ranged" or skill["range"] == "front_aoe":
		return true
	var has_front: bool = false
	for u in units:
		if u["side"] == "enemy" and u["alive"] and u["row"] == "front":
			has_front = true
			break
	return (not has_front) or enemy["row"] == "front"


func _get_effective_mp(skill: Dictionary) -> int:
	if momentum_state["active"] and momentum_state["duel_double"]:
		return int(floor(float(skill["mp"]) * 0.5))
	return int(skill["mp"])


func _can_use_skill(actor: Dictionary, skill: Dictionary) -> bool:
	if skill.get("once", false) and used_ultimates.has(actor["id"] + "_" + skill["id"]):
		return false
	if actor["mp"] < _get_effective_mp(skill):
		return false
	if actor["momentum"] < skill["mom_cost"]:
		return false
	return true


func _execute_skill(actor: Dictionary, skill: Dictionary, primary_target: Dictionary) -> void:
	var mp_cost := _get_effective_mp(skill)
	actor["mp"] = maxi(0, actor["mp"] - mp_cost)
	actor["momentum"] = clampi(actor["momentum"] - skill["mom_cost"] + skill["mom_gain"], 0, 100)
	if skill.get("once", false):
		used_ultimates[actor["id"] + "_" + skill["id"]] = true

	_animate_card(actor["id"], "lunge_right")

	if skill["range"] == "self_guard_back":
		actor["guarding_back"] = true
		actor["guarding"] = true
		_spawn_float(actor["id"], "護衛後排！", COL_GREEN)
		_add_log("counter", "%s 施展【%s】，橫身護住後排隊友，準備拆解切後排攻勢！" % [actor["name"], skill["name"]])
		_finish_player_action(actor, false, "")
		return

	var tags: Array = skill["tags"]
	if tags.has("counter_stance"):
		actor["counter_buff"] = true

	var skill_elem: String = actor["elem"] if skill["elem"] == "dynamic" else skill["elem"]
	var targets: Array = []
	if skill["range"] == "front_aoe":
		for u in units:
			if u["side"] == "enemy" and u["alive"] and u["row"] == "front":
				targets.append(u)
		if targets.is_empty():
			for u in units:
				if u["side"] == "enemy" and u["alive"]:
					targets.append(u)
	else:
		targets.append(primary_target)

	var triggered_momentum := false
	var momentum_target_id := ""

	for target in targets:
		var mult: float = float(skill["power"])
		var stagger_gain: int = int(skill["stagger"])
		var notes: Array = []

		# 1. 決鬥身位
		if mode == "duel" and WEAPON_BEST_DIST.has(skill["weapon"]):
			if WEAPON_BEST_DIST[skill["weapon"]] == duel_distance:
				mult *= 1.15
				notes.append("優勢身位")
			else:
				mult *= 0.72
				notes.append("非優勢身位 -28%")

		# 2. 乘勢加成
		if momentum_state["active"] and momentum_state["duel_double"]:
			mult *= 1.3
			notes.append("乘勢二連 +30%")
		elif momentum_state["active"] and momentum_state["bonus_dmg_pct"] > 0:
			mult *= (1.0 + float(momentum_state["bonus_dmg_pct"]) / 100.0)
			notes.append("接力增傷 +%d%%" % momentum_state["bonus_dmg_pct"])

		# 3. 窺心識破
		if tags.has("reveal"):
			if not target["intent_revealed"]:
				target["intent_revealed"] = true
				notes.append("識破意圖")
				_spawn_float(target["id"], "看破意圖！", COL_YIN)
			for w in target["weaknesses"]:
				if not w["revealed"]:
					w["revealed"] = true
					notes.append("揭露弱點[%s]" % w["key"])
					break

		# 4. 見招拆招
		var countered := false
		var cur_intent = target["current_intent"]
		if cur_intent != null:
			if cur_intent["type"] == "charge" and tags.has("interrupt_charge"):
				countered = true
				mult *= 1.25
				stagger_gain += 32
				target["current_intent"] = INTENTS["strike"]
				target["intent_revealed"] = true
				actor["momentum"] = mini(100, actor["momentum"] + 22)
				notes.append("拆招成功（打斷蓄力）")
				_flash_banner("見招拆招・打斷蓄力！", "%s 以「%s」破去蓄力，氣勢大漲！" % [actor["name"], skill["name"]])
			elif cur_intent["type"] == "counter" and tags.has("break_guard"):
				countered = true
				mult *= 1.3
				stagger_gain += 35
				target["current_intent"] = INTENTS["strike"]
				target["intent_revealed"] = true
				actor["momentum"] = mini(100, actor["momentum"] + 22)
				notes.append("拆招成功（破除架招）")
				_flash_banner("見招拆招・一力破法！", "%s 以「%s」震碎架招反擊！" % [actor["name"], skill["name"]])
			elif cur_intent["type"] == "poison" and tags.has("interrupt_poison"):
				countered = true
				stagger_gain += 35
				target["current_intent"] = INTENTS["strike"]
				target["intent_revealed"] = true
				target["statuses"].append({"name": "定身打斷", "turns": 1})
				actor["momentum"] = mini(100, actor["momentum"] + 20)
				notes.append("拆招成功（斷毒定身）")
				_flash_banner("見招拆招・截斷毒招！", "%s 以「%s」打斷施毒！" % [actor["name"], skill["name"]])

		var enemy_counter := false
		if not countered and cur_intent != null and cur_intent["type"] == "counter" and not tags.has("ignore_guard"):
			mult *= 0.55
			stagger_gain = roundi(float(stagger_gain) * 0.4)
			notes.append("遭架招格擋")
			enemy_counter = true

		# 5. 弱點
		var hit_weak := false
		for w in target["weaknesses"]:
			if w["key"] == skill["weapon"] or (w["key"] == "陽" and skill_elem == "yang") or (w["key"] == "陰" and skill_elem == "yin"):
				w["revealed"] = true
				hit_weak = true
		if hit_weak:
			mult *= 1.25
			stagger_gain += 22
			actor["momentum"] = mini(100, actor["momentum"] + 12)
			notes.append("命中弱點")

		# 6. 陣法減免
		if _is_formation_active():
			mult *= 0.8
			stagger_gain = roundi(float(stagger_gain) * 0.75)

		# 7. 破綻疊倍
		var was_broken: bool = target["broken"]
		if was_broken:
			if tags.has("break_finisher"):
				mult *= 1.35
				notes.append("破綻收割")
			mult *= float(target["break_mult"])
			target["break_mult"] = snappedf(float(target["break_mult"]) + 0.3, 0.1)

		# 8. 陰陽震盪
		var yinyang := false
		if momentum_state["active"] and was_broken and momentum_state["target_id"] == target["id"] \
			and momentum_state["last_element"] != "" and skill_elem != "outer" and skill_elem != momentum_state["last_element"]:
			yinyang = true
			mult *= 1.35
			target["gauge"] -= 360.0
			target["statuses"].append({"name": "內傷", "turns": 2})
			notes.append("⚡陰陽震盪")
			_flash_banner("⚡ 陰陽震盪！", "一陽一陰激盪破綻，追加內傷並大幅延後行動軸！")
			_add_log("yinyang", "⚡ 觸發【陰陽震盪】！%s 震傷 %s 經脈並大幅延後其行動軸！" % [actor["name"], target["name"]])

		if tags.has("pierce") or tags.has("freeze"):
			target["gauge"] -= 180.0

		var def_factor: float = 0.2 if tags.has("ignore_guard") else 0.65
		var raw: float = (float(actor["atk"]) * 1.65 - float(target["def"]) * def_factor) * mult
		var dmg := maxi(12, roundi(raw * randf_range(0.96, 1.04)))

		target["hp"] = maxi(0, target["hp"] - dmg)
		_animate_card(target["id"], "shake")
		var float_col := COL_PURPLE if yinyang else (COL_BREAK if was_broken else COL_MOMENTUM)
		_spawn_float(target["id"], ("%s-%d" % ["★ " if (hit_weak or was_broken) else "", dmg]), float_col)

		var note_str := ("（%s）" % "・".join(notes)) if not notes.is_empty() else ""
		_add_log("counter" if countered else ("break" if was_broken else "normal"),
			"%s 使出【%s】擊中 %s，造成 %d 點傷害%s。" % [actor["name"], skill["name"], target["name"], dmg, note_str])

		if not target["broken"] and target["hp"] > 0:
			target["stagger"] = mini(target["max_stagger"], target["stagger"] + stagger_gain)
			if target["stagger"] >= target["max_stagger"]:
				_trigger_break(target, actor)
				triggered_momentum = true
				momentum_target_id = target["id"]

		if target["hp"] <= 0:
			target["alive"] = false
			triggered_momentum = true
			momentum_target_id = target["id"]
			_add_log("break", "%s 氣血歸零倒下！" % target["name"])
			_handle_row_promotion()
			if target["is_eye"] and not formation_broken:
				_shatter_formation()
		elif enemy_counter:
			var c_dmg := maxi(10, roundi(float(target["atk"]) * 0.85 - float(actor["def"]) * 0.5))
			actor["hp"] = maxi(1, actor["hp"] - c_dmg)
			_animate_card(actor["id"], "shake")
			_spawn_float(actor["id"], "反擊 -%d" % c_dmg, COL_BREAK)
			_add_log("enemy", "%s 架招反擊，反震 %s %d 點傷害！" % [target["name"], actor["name"], c_dmg])

	if skill_elem != "outer":
		momentum_state["last_element"] = skill_elem
	if not primary_target.is_empty():
		momentum_state["target_id"] = primary_target["id"]

	_finish_player_action(actor, triggered_momentum, momentum_target_id)


func _trigger_break(target: Dictionary, actor: Dictionary) -> void:
	target["broken"] = true
	target["break_mult"] = 1.3
	target["break_turns"] = 1
	target["current_intent"] = null
	_spawn_float(target["id"], "破綻！1.3x", COL_BREAK)
	_add_log("break", "💥 %s 打出【破綻】！%s 防禦崩潰（目前倍率 1.3x，受擊再 +0.3x）！" % [actor["name"], target["name"]])
	_flash_banner("打出破綻！", "%s 露出破綻，獲得【乘勢】額外行動！" % target["name"])
	if target["is_eye"] and not formation_broken:
		_shatter_formation()


func _is_formation_active() -> bool:
	if mode != "team" or formation_broken:
		return false
	var eye_ok := false
	var other_alive := false
	for u in units:
		if u["side"] == "enemy" and u["alive"]:
			if u["is_eye"] and not u["broken"]:
				eye_ok = true
			elif not u["is_eye"]:
				other_alive = true
	return eye_ok and other_alive


func _shatter_formation() -> void:
	formation_broken = true
	_add_log("break", "🔥 陣眼崩潰！【綠林車輪陣】大破，敵方全員陷入破綻！")
	_flash_banner("陣破！車輪陣瓦解！", "敵方全員陷入破綻，可發動【全隊圍攻】或【逼降談判】！")
	for e in units:
		if e["side"] == "enemy" and e["alive"] and not e["broken"]:
			e["broken"] = true
			e["stagger"] = e["max_stagger"]
			e["break_mult"] = 1.3
			e["break_turns"] = 1
			e["current_intent"] = null


func _handle_row_promotion() -> void:
	if mode != "team":
		return
	for u in units:
		if u["side"] == "enemy" and u["alive"] and u["row"] == "front":
			return
	var promoted := false
	for u in units:
		if u["side"] == "enemy" and u["alive"] and u["row"] == "back":
			u["row"] = "front"
			promoted = true
	if promoted:
		_add_log("system", "敵方前排全倒，後排自動補上前排！")


func _finish_player_action(actor: Dictionary, triggered_momentum: bool, momentum_target_id: String) -> void:
	var gen := battle_gen
	selected_skill_id = ""
	if _check_battle_end():
		_render_all()
		return

	if triggered_momentum and momentum_state["chain_count"] < 2:
		momentum_state["active"] = true
		momentum_state["chain_count"] += 1
		momentum_state["bonus_dmg_pct"] = 15 * momentum_state["chain_count"]
		if momentum_target_id != "":
			momentum_state["target_id"] = momentum_target_id

		if mode == "duel":
			momentum_state["duel_double"] = true
			_add_log("system", "⚡ 【乘勢・二連招】%s 乘勢再動！下一招內力減半、威力 +30%！" % actor["name"])
			phase = "PLAYER_TURN"
			_render_all()
			return
		else:
			var alive_allies := 0
			for u in units:
				if u["side"] == "ally" and u["alive"]:
					alive_allies += 1
			if alive_allies > 1:
				phase = "BATON_PASS"
				_add_log("system", "⚡ 【乘勢接力】可自己追擊或交棒給隊友，傳遞 +%d%% 增傷！" % momentum_state["bonus_dmg_pct"])
				_render_all()
				return
			else:
				phase = "PLAYER_TURN"
				_render_all()
				return

	momentum_state = {
		"active": false, "chain_count": 0, "last_element": "",
		"target_id": "", "bonus_dmg_pct": 0, "duel_double": false
	}
	_render_all()
	await _wait_sec(0.4)
	if gen == battle_gen:
		_advance_turn()


func _pass_baton_to(ally: Dictionary) -> void:
	active_unit_id = ally["id"]
	phase = "PLAYER_TURN"
	selected_skill_id = ""
	ally["momentum"] = mini(100, ally["momentum"] + 15)
	_spawn_float(ally["id"], "接招！氣勢+15", COL_MOMENTUM)
	_add_log("system", "🤝 乘勢交棒給 %s！承接 +%d%% 增傷與氣勢。" % [ally["name"], momentum_state["bonus_dmg_pct"]])
	_render_all()


# ============================================================
#  標準行動：架招、運功、換位、用藥、圍攻、逼降
# ============================================================
func _do_guard() -> void:
	if phase != "PLAYER_TURN":
		return
	var actor := _get_unit(active_unit_id)
	actor["guarding"] = true
	actor["momentum"] = mini(100, actor["momentum"] + 20)
	_spawn_float(actor["id"], "架招防禦", COL_GREEN)
	_add_log("counter", "%s 擺出【架招】姿態，減傷 50%% 並累積 20 氣勢！" % actor["name"])
	_finish_player_action(actor, false, "")


func _do_meditate() -> void:
	if phase != "PLAYER_TURN":
		return
	var actor := _get_unit(active_unit_id)
	var gain := 38
	actor["mp"] = mini(actor["max_mp"], actor["mp"] + gain)
	var msg := "%s 靜氣【運功】，恢復 %d 點內力。" % [actor["name"], gain]
	if mode == "duel":
		actor["elem"] = "yin" if actor["elem"] == "yang" else "yang"
		var el_txt := "陽剛" if actor["elem"] == "yang" else "陰柔"
		msg += " 晦明功流轉，切換為【%s】！" % el_txt
		_spawn_float(actor["id"], "切為%s・內力+%d" % [el_txt, gain], COL_YANG if actor["elem"] == "yang" else COL_YIN)
	else:
		_spawn_float(actor["id"], "內力 +%d" % gain, COL_YIN)
	_add_log("system", msg)
	_finish_player_action(actor, false, "")


func _do_swap_row() -> void:
	if phase != "PLAYER_TURN":
		return
	var actor := _get_unit(active_unit_id)
	actor["row"] = "back" if actor["row"] == "front" else "front"
	var row_txt := "前排" if actor["row"] == "front" else "後排"
	_spawn_float(actor["id"], "移至" + row_txt, COL_OUTER)
	_add_log("system", "%s 輕功換位，移至【%s】。" % [actor["name"], row_txt])
	_finish_player_action(actor, false, "")


func _do_duel_move(delta: int) -> void:
	if phase != "PLAYER_TURN":
		return
	var next_d := clampi(duel_distance + delta, 0, 2)
	if next_d == duel_distance:
		return
	var actor := _get_unit(active_unit_id)
	duel_distance = next_d
	_spawn_float(actor["id"], "身位：" + DIST_SHORT[next_d], COL_MOMENTUM)
	_add_log("system", "%s 變換步法，雙方拉至【%s】。" % [actor["name"], DIST_NAMES[next_d]])
	_finish_player_action(actor, false, "")


func _do_potion() -> void:
	if phase != "PLAYER_TURN" or potions <= 0:
		return
	var actor := _get_unit(active_unit_id)
	potions -= 1
	actor["hp"] = mini(actor["max_hp"], actor["hp"] + 130)
	actor["mp"] = mini(actor["max_mp"], actor["mp"] + 22)
	actor["shield"] = 45
	_spawn_float(actor["id"], "氣血+130 護盾", COL_GREEN)
	_add_log("system", "%s 服下【金創丹】，恢復 130 氣血、22 內力並獲 45 護盾。" % actor["name"])
	_finish_player_action(actor, false, "")


func _can_all_out_attack() -> bool:
	var has_enemy := false
	for u in units:
		if u["side"] == "enemy" and u["alive"]:
			has_enemy = true
			if not u["broken"]:
				return false
	return has_enemy


func _do_all_out_attack() -> void:
	var gen := battle_gen
	if not _can_all_out_attack() or phase != "PLAYER_TURN":
		return
	_flash_banner("全隊圍攻！", "趁敵軍全體破綻，合圍齊發！")
	_add_log("yinyang", "🔥 【全隊圍攻】我方全體齊上，對破綻中的敵軍發動總攻！")
	var total_atk := 0
	for a in units:
		if a["side"] == "ally" and a["alive"]:
			total_atk += int(a["atk"])
	for e in units:
		if e["side"] == "enemy" and e["alive"]:
			var dmg := roundi(float(total_atk) * 1.15 * float(e["break_mult"]))
			e["hp"] = maxi(0, e["hp"] - dmg)
			_animate_card(e["id"], "shake")
			_spawn_float(e["id"], "圍攻 -%d" % dmg, COL_MOMENTUM)
			if e["hp"] <= 0:
				e["alive"] = false
	momentum_state = {
		"active": false, "chain_count": 0, "last_element": "",
		"target_id": "", "bonus_dmg_pct": 0, "duel_double": false
	}
	_render_all()
	if not _check_battle_end():
		await _wait_sec(0.8)
		if gen == battle_gen:
			_advance_turn()


func _open_negotiate_modal() -> void:
	_show_modal("逼降談判（留活口）",
		"敵方陣腳大亂，已無再戰之力。依《戰鬥系統》第 10 節，選擇你的處置方式：",
		[
			{"title": "🔍 逼問情報後放走", "sub": "獲得幕後線索（info_），對方欠一份人情，但可能外洩武功路數。", "cb": func(): _resolve_negotiate("interrogate")},
			{"title": "💰 索要財物並逼其求饒", "sub": "繳獲銀兩 18 貫與丹藥，性格微幅偏向狠／詭。", "cb": func(): _resolve_negotiate("extort")},
			{"title": "🕊️ 直接放走（不結死仇）", "sub": "綠林盟記你一份恩（en_），五台戒律無損。", "cb": func(): _resolve_negotiate("release")},
			{"title": "↩ 返回戰鬥", "sub": "繼續動手分出勝負。", "cb": _close_modal}
		]
	)


func _resolve_negotiate(choice: String) -> void:
	_close_modal()
	var msg := ""
	if choice == "interrogate":
		msg = "你逼問出這夥人是受幕後黑手差遣（獲得情報線索），隨後放他們離去。"
	elif choice == "extort":
		msg = "敵人磕頭求饒，交出 18 貫盤纏與傷藥後狼狽逃竄。"
	else:
		msg = "你收刀放人，綠林頭目抱拳記下這份人情，率眾退去。"
	for e in units:
		if e["side"] == "enemy":
			e["alive"] = false
	phase = "OVER"
	_add_log("system", "【逼降成功】" + msg)
	_render_all()
	_show_modal("不戰而屈人之兵", msg, [
		{"title": "↺ 再打一場", "sub": "重新開始本模式。", "cb": func(): init_battle(mode)},
		{"title": "⇄ 切換模式試玩", "sub": "切換至另一種戰鬥空間（隊伍戰／決鬥）。", "cb": func(): init_battle("duel" if mode == "team" else "team")}
	])


# ============================================================
#  敵方 AI 與我方自動 AI
# ============================================================
func _execute_enemy_turn(enemy: Dictionary) -> void:
	var gen := battle_gen
	if not enemy["alive"]:
		_advance_turn()
		return
	var intent: Dictionary = enemy["current_intent"] if enemy["current_intent"] != null else INTENTS["strike"]
	var alive_allies: Array = []
	for u in units:
		if u["side"] == "ally" and u["alive"]:
			alive_allies.append(u)
	if alive_allies.is_empty():
		_check_battle_end()
		return

	if mode == "duel" and duel_distance != 1 and randf() < 0.45:
		duel_distance = 1
		_spawn_float(enemy["id"], "拉回中距！", COL_YANG)
		_add_log("enemy", "%s 步法一錯，將身位拉回擅長的【中距】！" % enemy["name"])

	_animate_card(enemy["id"], "lunge_left")

	var front_allies: Array = []
	var back_allies: Array = []
	for a in alive_allies:
		if a["row"] == "front":
			front_allies.append(a)
		else:
			back_allies.append(a)

	var target: Dictionary = {}
	if intent["type"] == "backdive" and not back_allies.is_empty():
		var guardian: Dictionary = {}
		for a in front_allies:
			if a["guarding_back"]:
				guardian = a
				break
		if not guardian.is_empty():
			target = guardian
			enemy["stagger"] = mini(enemy["max_stagger"], enemy["stagger"] + 36)
			guardian["momentum"] = mini(100, guardian["momentum"] + 24)
			_flash_banner("見招拆招・替擋成功！", "%s 以「大悲救苦掌」攔截切後排，敵人大幅動搖！" % guardian["name"])
			_add_log("counter", "🛡️ %s 挺身替後排擋下 %s 突襲，拆招成功！" % [guardian["name"], enemy["name"]])
			if enemy["stagger"] >= enemy["max_stagger"]:
				_trigger_break(enemy, guardian)
		else:
			target = back_allies[0]
	else:
		target = front_allies[randi() % front_allies.size()] if not front_allies.is_empty() else alive_allies[0]

	var dmg := maxi(10, roundi((float(enemy["atk"]) * 1.45 - float(target["def"]) * 0.55) * float(intent["dmg_mult"])))
	if target["guarding"]:
		dmg = roundi(float(dmg) * 0.48)
		if intent["type"] == "charge":
			enemy["stagger"] = mini(enemy["max_stagger"], enemy["stagger"] + 34)
			target["momentum"] = mini(100, target["momentum"] + 22)
			_flash_banner("架招卸力・反震動搖！", "%s 穩穩架住蓄力重劈！" % target["name"])
			_add_log("counter", "🛡️ %s 以【架招】硬卸蓄力重劈，反震 %s 動搖 +34！" % [target["name"], enemy["name"]])
			if enemy["stagger"] >= enemy["max_stagger"]:
				_trigger_break(enemy, target)

	if target["shield"] > 0:
		var abs_dmg := mini(target["shield"], dmg)
		target["shield"] -= abs_dmg
		dmg -= abs_dmg

	target["hp"] = maxi(0, target["hp"] - dmg)
	_animate_card(target["id"], "shake")
	_spawn_float(target["id"], "-%d" % dmg, COL_BREAK)

	if intent["type"] == "poison":
		target["statuses"].append({"name": "中毒", "turns": 2})
		_add_log("enemy", "%s 施放【枯榮散】，%s 受傷 %d 並陷入中毒！" % [enemy["name"], target["name"], dmg])
	else:
		_add_log("enemy", "%s 發動%s，擊中 %s 造成 %d 點傷害。" % [enemy["name"], intent["label"], target["name"], dmg])

	if target["counter_buff"] and target["hp"] > 0 and enemy["alive"]:
		var r_dmg := roundi(float(target["atk"]) * 0.95)
		enemy["hp"] = maxi(0, enemy["hp"] - r_dmg)
		enemy["stagger"] = mini(enemy["max_stagger"], enemy["stagger"] + 18)
		_spawn_float(enemy["id"], "反斬 -%d" % r_dmg, COL_MOMENTUM)
		_add_log("counter", "⚔ %s 觸發【邊城刀法】反擊，回斬 %s %d 點傷害！" % [target["name"], enemy["name"], r_dmg])
		if enemy["hp"] <= 0:
			enemy["alive"] = false
			_handle_row_promotion()
			if enemy["is_eye"] and not formation_broken:
				_shatter_formation()
		elif not enemy["broken"] and enemy["stagger"] >= enemy["max_stagger"]:
			_trigger_break(enemy, target)

	if target["hp"] <= 0:
		target["alive"] = false
		_add_log("enemy", "%s 重傷倒下！" % target["name"])

	if enemy["alive"] and not enemy["broken"]:
		_roll_enemy_intent(enemy)

	_render_all()
	if not _check_battle_end():
		await _wait_sec(0.55)
		if gen == battle_gen:
			_advance_turn()


func _run_ally_ai(actor: Dictionary) -> void:
	var enemies: Array = []
	for u in units:
		if u["side"] == "enemy" and u["alive"]:
			enemies.append(u)
	if enemies.is_empty():
		return
	for sid in actor["skills"]:
		var sk: Dictionary = SKILLS[sid]
		if not _can_use_skill(actor, sk):
			continue
		var tags: Array = sk["tags"]
		if tags.has("protect_back"):
			for e in enemies:
				if e["intent_revealed"] and e["current_intent"] != null and e["current_intent"]["type"] == "backdive":
					_execute_skill(actor, sk, {})
					return
		if tags.has("break_guard"):
			for e in enemies:
				if e["intent_revealed"] and e["current_intent"] != null and e["current_intent"]["type"] == "counter" and _is_valid_target(actor, sk, e):
					_execute_skill(actor, sk, e)
					return
		if tags.has("interrupt_poison"):
			for e in enemies:
				if e["intent_revealed"] and e["current_intent"] != null and e["current_intent"]["type"] == "poison" and _is_valid_target(actor, sk, e):
					_execute_skill(actor, sk, e)
					return
		if tags.has("break_finisher"):
			for e in enemies:
				if e["broken"] and _is_valid_target(actor, sk, e):
					_execute_skill(actor, sk, e)
					return
	var basic: Dictionary = SKILLS[actor["skills"][0]]
	for e in enemies:
		if _is_valid_target(actor, basic, e):
			_execute_skill(actor, basic, e)
			return
	_execute_skill(actor, basic, enemies[0])


func _check_battle_end() -> bool:
	var a_cnt := 0
	var e_cnt := 0
	for u in units:
		if u["alive"]:
			if u["side"] == "ally":
				a_cnt += 1
			else:
				e_cnt += 1
	if e_cnt == 0:
		phase = "OVER"
		_show_modal("大獲全勝！",
			"共歷經 %d 回合制伏對手。你可以再打一場，或切換體驗另一種戰鬥模式：" % turn_count,
			[
				{"title": "🕊️ 留活口（擊敗不殺）並再打一場", "sub": "不觸犯五台戒律，不累積暴露值。", "cb": func(): init_battle(mode)},
				{"title": "⇄ 切換至%s" % ("決鬥（1v1 三段身位）" if mode == "team" else "隊伍戰（3v3 前後排＋破陣）"), "sub": "測試另一種空間與乘勢規則。", "cb": func(): init_battle("duel" if mode == "team" else "team")}
			]
		)
		return true
	if a_cnt == 0:
		phase = "OVER"
		_show_modal("力竭落敗",
			"依《戰鬥系統》第 13.2 節，戰敗可銜接重傷、被救或奇遇劇情；原型中可隨時重試。",
			[{"title": "↺ 重新挑戰本局", "sub": "再來一局。", "cb": func(): init_battle(mode)}]
		)
		return true
	return false


# ============================================================
#  UI 渲染
# ============================================================
func _clear_children(node: Node) -> void:
	for c in node.get_children():
		c.queue_free()


func _render_all() -> void:
	_render_timeline()
	_render_stage()
	_render_command_deck()
	turn_label.text = "第 %d 回合" % turn_count
	potions_label.text = "金創丹 ×%d" % potions


func _render_timeline() -> void:
	_clear_children(timeline_box)
	var nodes := _get_upcoming_timeline(8)
	for i in range(nodes.size()):
		var n: Dictionary = nodes[i]
		var p := PanelContainer.new()
		var border := COL_MOMENTUM if n["is_momentum"] else (COL_GOLD if i == 0 else (COL_GREEN if n["side"] == "ally" else COL_CINNABAR))
		var bg := Color("#3a3020") if (i == 0 or n["is_momentum"]) else COL_CARD
		p.add_theme_stylebox_override("panel", _make_style(bg, border, 2 if i == 0 else 1, 5, 6))
		var lbl := Label.new()
		lbl.text = ("%s %s" % ["●" if n["side"] == "ally" else "◆", n["name"]])
		lbl.add_theme_font_size_override("font_size", 12)
		p.add_child(lbl)
		timeline_box.add_child(p)


func _render_stage() -> void:
	# Top banner
	_clear_children(stage_banner_box)
	var fp := PanelContainer.new()
	if mode == "team":
		if _is_formation_active():
			fp.add_theme_stylebox_override("panel", _make_style(Color(0.71, 0.22, 0.18, 0.2), COL_CINNABAR, 1, 10, 6))
			var l := Label.new()
			l.text = "⛨ 敵方結陣：綠林車輪陣（減傷 20%、動搖 -25%｜擊破「陣眼」即破陣）"
			l.add_theme_font_size_override("font_size", 12)
			l.add_theme_color_override("font_color", Color("#f5b4ad"))
			fp.add_child(l)
		else:
			fp.add_theme_stylebox_override("panel", _make_style(Color(0.41, 0.65, 0.45, 0.18), COL_GREEN, 1, 10, 6))
			var l := Label.new()
			l.text = "✓ 綠林車輪陣已破"
			l.add_theme_font_size_override("font_size", 12)
			l.add_theme_color_override("font_color", Color("#a9e3b2"))
			fp.add_child(l)
	else:
		fp.add_theme_stylebox_override("panel", _make_style(Color(0.41, 0.65, 0.45, 0.18), COL_GREEN, 1, 10, 6))
		var l := Label.new()
		l.text = "⚔ 決鬥規則：三段身位・乘勢觸發本回合二連招・運功切換陽↔陰"
		l.add_theme_font_size_override("font_size", 12)
		l.add_theme_color_override("font_color", Color("#a9e3b2"))
		fp.add_child(l)
	stage_banner_box.add_child(fp)

	if momentum_state["active"]:
		var mp := PanelContainer.new()
		mp.add_theme_stylebox_override("panel", _make_style(Color(0.9, 0.72, 0.36, 0.25), COL_MOMENTUM, 1, 10, 6))
		var ml := Label.new()
		var eh := ""
		if momentum_state["last_element"] != "":
			eh = "（前招：%s → 接%s觸發陰陽震盪！）" % [
				"陽剛" if momentum_state["last_element"] == "yang" else "陰柔",
				"陰柔" if momentum_state["last_element"] == "yang" else "陽剛"
			]
		ml.text = "⚡ 乘勢連鎖 #%d・增傷 +%d%% %s" % [momentum_state["chain_count"], momentum_state["bonus_dmg_pct"], eh]
		ml.add_theme_font_size_override("font_size", 12)
		ml.add_theme_color_override("font_color", Color("#ffe7ad"))
		mp.add_child(ml)
		stage_banner_box.add_child(mp)

	# Duel distance bar
	duel_track_box.visible = (mode == "duel")
	if mode == "duel":
		_clear_children(duel_track_box)
		for d in range(3):
			var dp := PanelContainer.new()
			var active := (duel_distance == d)
			dp.add_theme_stylebox_override("panel", _make_style(Color("#342b1d") if active else COL_PANEL, COL_GOLD if active else COL_BORDER, 2 if active else 1, 6, 8))
			var dl := Label.new()
			dl.text = DIST_NAMES[d]
			dl.add_theme_font_size_override("font_size", 12)
			dl.add_theme_color_override("font_color", Color("#ffe4a8") if active else COL_MUTED)
			dp.add_child(dl)
			duel_track_box.add_child(dp)

	# Arena columns
	_clear_children(arena_box)
	unit_card_nodes.clear()

	if mode == "duel":
		var col_a := _make_row_column("我方", [units[0]])
		var mid := Label.new()
		mid.text = "━━ %s ━━" % DIST_SHORT[duel_distance]
		mid.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		mid.add_theme_color_override("font_color", COL_GOLD)
		var col_e := _make_row_column("對手", [units[1]])
		arena_box.add_child(col_a)
		arena_box.add_child(mid)
		arena_box.add_child(col_e)
	else:
		var ab: Array = []
		var af: Array = []
		var ef: Array = []
		var eb: Array = []
		for u in units:
			if u["side"] == "ally":
				if u["row"] == "back": ab.append(u)
				else: af.append(u)
			else:
				if u["row"] == "front": ef.append(u)
				else: eb.append(u)
		arena_box.add_child(_make_row_column("我方後排", ab))
		arena_box.add_child(_make_row_column("我方前排", af))
		var sep := VSeparator.new()
		arena_box.add_child(sep)
		arena_box.add_child(_make_row_column("敵方前排", ef))
		arena_box.add_child(_make_row_column("敵方後排", eb))


func _make_row_column(title: String, list: Array) -> VBoxContainer:
	var col := VBoxContainer.new()
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.alignment = BoxContainer.ALIGNMENT_CENTER
	col.add_theme_constant_override("separation", 8)

	var h := Label.new()
	h.text = title
	h.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	h.add_theme_font_size_override("font_size", 11)
	h.add_theme_color_override("font_color", COL_MUTED)
	col.add_child(h)

	if list.is_empty():
		var empty := Label.new()
		empty.text = "（空）"
		empty.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		empty.add_theme_font_size_override("font_size", 11)
		empty.add_theme_color_override("font_color", COL_BORDER)
		col.add_child(empty)
	else:
		for u in list:
			col.add_child(_build_unit_card(u))
	return col


func _build_unit_card(u: Dictionary) -> PanelContainer:
	var actor := _get_unit(active_unit_id)
	var sel_skill: Dictionary = SKILLS[selected_skill_id] if selected_skill_id != "" else {}
	var is_acting: bool = (u["id"] == active_unit_id and u["alive"])
	var is_targetable: bool = (phase == "PLAYER_TURN" and not sel_skill.is_empty() and u["side"] == "enemy" and _is_valid_target(actor, sel_skill, u))
	var is_baton: bool = (phase == "BATON_PASS" and u["side"] == "ally" and u["alive"])

	var border := COL_BORDER
	var bg := COL_CARD
	var bw := 1
	if not u["alive"]:
		bg = Color("#181614")
	elif is_targetable:
		border = COL_BREAK
		bg = Color("#312220")
		bw = 2
	elif is_baton:
		border = COL_MOMENTUM
		bg = Color("#332b1d")
		bw = 2
	elif is_acting:
		border = COL_GOLD
		bg = Color("#2d261d")
		bw = 2
	elif u["broken"]:
		border = COL_BREAK
		bg = Color("#2b1c1a")

	var card := PanelContainer.new()
	card.add_theme_stylebox_override("panel", _make_style(bg, border, bw, 7, 9))
	card.modulate = Color(1, 1, 1, 0.38) if not u["alive"] else Color.WHITE
	if is_targetable or is_baton:
		card.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	card.gui_input.connect(func(ev: InputEvent):
		if ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT:
			_on_unit_clicked(u["id"])
	)
	unit_card_nodes[u["id"]] = card

	var vb := VBoxContainer.new()
	vb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vb.add_theme_constant_override("separation", 4)
	card.add_child(vb)

	# 敵人意圖列
	if u["side"] == "enemy" and u["alive"]:
		var il := Label.new()
		il.mouse_filter = Control.MOUSE_FILTER_IGNORE
		il.add_theme_font_size_override("font_size", 11)
		if u["broken"]:
			il.text = "💥 破綻中（無法行動）｜%.1fx 傷害" % float(u["break_mult"])
			il.add_theme_color_override("font_color", COL_BREAK)
		elif u["current_intent"] != null:
			if u["intent_revealed"]:
				il.text = "意圖：%s" % u["current_intent"]["label"]
				il.add_theme_color_override("font_color", u["current_intent"]["color"])
			else:
				il.text = "意圖：❓ 虛實難測（窺心劍可識破）"
				il.add_theme_color_override("font_color", COL_OUTER)
		vb.add_child(il)

	# 頭像字徽 + 名稱
	var top := HBoxContainer.new()
	top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top.add_theme_constant_override("separation", 8)
	vb.add_child(top)

	var av := PanelContainer.new()
	av.mouse_filter = Control.MOUSE_FILTER_IGNORE
	av.custom_minimum_size = Vector2(34, 34)
	var av_col := COL_CINNABAR if u["side"] == "enemy" else (COL_YANG if u["elem"] == "yang" else COL_YIN)
	av.add_theme_stylebox_override("panel", _make_style(Color(av_col.r, av_col.g, av_col.b, 0.22), av_col, 1, 6, 4))
	var av_l := Label.new()
	av_l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	av_l.text = u["glyph"]
	av_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	av_l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	av_l.add_theme_color_override("font_color", av_col.lightened(0.25))
	av.add_child(av_l)
	top.add_child(av)

	var meta := VBoxContainer.new()
	meta.mouse_filter = Control.MOUSE_FILTER_IGNORE
	meta.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	meta.add_theme_constant_override("separation", 0)
	var name_l := Label.new()
	name_l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	name_l.text = "%s [%s]" % [u["name"], "陽" if u["elem"] == "yang" else "陰"]
	name_l.add_theme_font_size_override("font_size", 13)
	var sect_l := Label.new()
	sect_l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	sect_l.text = u["sect"]
	sect_l.add_theme_font_size_override("font_size", 10)
	sect_l.add_theme_color_override("font_color", COL_MUTED)
	meta.add_child(name_l)
	meta.add_child(sect_l)
	top.add_child(meta)

	# 數值條
	vb.add_child(_make_bar("氣血", u["hp"], u["max_hp"], COL_HP))
	if u["side"] == "ally":
		vb.add_child(_make_bar("內力", u["mp"], u["max_mp"], COL_MP))
		vb.add_child(_make_bar("氣勢", u["momentum"], 100, COL_MOMENTUM))
	else:
		if u["broken"]:
			vb.add_child(_make_bar("破綻倍率 %.1fx" % float(u["break_mult"]), 100, 100, COL_BREAK))
		else:
			vb.add_child(_make_bar("動搖", u["stagger"], u["max_stagger"], COL_STAGGER))

	# 弱點與狀態標籤
	var tags_txt: Array = []
	if u["is_eye"] and u["alive"] and not formation_broken:
		tags_txt.append("[陣眼]")
	if u["guarding_back"]:
		tags_txt.append("[護衛後排]")
	elif u["guarding"]:
		tags_txt.append("[架招]")
	if u["counter_buff"]:
		tags_txt.append("[反擊架勢]")
	if u["shield"] > 0:
		tags_txt.append("[護盾%d]" % u["shield"])
	for st in u["statuses"]:
		tags_txt.append("[%s(%d)]" % [st["name"], st["turns"]])
	if u["side"] == "enemy" and u.has("weaknesses"):
		for w in u["weaknesses"]:
			tags_txt.append("弱:%s" % (w["key"] if w["revealed"] else "?"))

	if not tags_txt.is_empty():
		var tl := Label.new()
		tl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		tl.text = " ".join(tags_txt)
		tl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		tl.add_theme_font_size_override("font_size", 10)
		tl.add_theme_color_override("font_color", COL_MOMENTUM)
		vb.add_child(tl)

	return card


func _make_bar(label_txt: String, val: int, max_val: int, col: Color) -> VBoxContainer:
	var vb := VBoxContainer.new()
	vb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vb.add_theme_constant_override("separation", 1)

	var lbl := Label.new()
	lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lbl.text = "%s %d/%d" % [label_txt, val, max_val]
	lbl.add_theme_font_size_override("font_size", 10)
	lbl.add_theme_color_override("font_color", COL_MUTED)
	vb.add_child(lbl)

	var pb := ProgressBar.new()
	pb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pb.custom_minimum_size = Vector2(0, 6)
	pb.show_percentage = false
	pb.max_value = maxf(1.0, float(max_val))
	pb.value = float(val)
	pb.add_theme_stylebox_override("background", _make_style(Color("#12100e"), Color.TRANSPARENT, 0, 3, 0))
	pb.add_theme_stylebox_override("fill", _make_style(col, Color.TRANSPARENT, 0, 3, 0))
	vb.add_child(pb)
	return vb


func _render_command_deck() -> void:
	_clear_children(action_tabs_box)
	_clear_children(skills_grid)
	var actor := _get_unit(active_unit_id)

	if phase == "OVER":
		actor_title_label.text = "戰鬥結束"
		action_hint_label.text = ""
		var b := Button.new()
		b.text = "↺ 重新開戰"
		_style_button(b, Color("#3a2b1d"), COL_MOMENTUM)
		b.pressed.connect(func(): init_battle(mode))
		action_tabs_box.add_child(b)
		return

	if phase == "ENEMY_TURN":
		actor_title_label.text = "敵方行動：%s" % (actor["name"] if not actor.is_empty() else "")
		action_hint_label.text = "敵軍正在出手…"
		return

	if phase == "BATON_PASS":
		actor_title_label.text = "⚡ 乘勢接力（+%d%% 增傷）" % momentum_state["bonus_dmg_pct"]
		action_hint_label.text = "請點擊上方【我方卡片】或下方按鈕交棒！"
		for u in units:
			if u["side"] == "ally" and u["alive"]:
				var b := Button.new()
				b.text = "交棒給 %s（%s）" % [u["name"], "陽" if u["elem"] == "yang" else "陰"]
				_style_button(b, Color("#3b2f1c"), COL_MOMENTUM, Color("#ffe9b5"))
				b.pressed.connect(_pass_baton_to.bind(u))
				action_tabs_box.add_child(b)
		return

	if actor.is_empty():
		return

	actor_title_label.text = "輪到行動：%s（%s｜氣勢 %d）" % [
		actor["name"], "陽剛" if actor["elem"] == "yang" else "陰柔", actor["momentum"]
	]

	if selected_skill_id != "":
		var sk: Dictionary = SKILLS[selected_skill_id]
		action_hint_label.text = "已選【%s】→ 請點亮紅框的敵方卡片，或點下方目標按鈕" % sk["name"]
		for u in units:
			if u["side"] == "enemy" and _is_valid_target(actor, sk, u):
				var tb := Button.new()
				tb.text = "🎯 攻擊：%s%s" % [u["name"], "（破綻）" if u["broken"] else ""]
				_style_button(tb, Color("#4a221f"), COL_BREAK, Color("#ffe4dc"))
				tb.pressed.connect(_on_unit_clicked.bind(u["id"]))
				action_tabs_box.add_child(tb)
		var cancel_b := Button.new()
		cancel_b.text = "✕ 取消選招"
		_style_button(cancel_b)
		cancel_b.pressed.connect(func():
			selected_skill_id = ""
			_render_all()
		)
		action_tabs_box.add_child(cancel_b)
	else:
		action_hint_label.text = "請選擇一門武學出招，或執行其他戰術行動"
		var b_guard := Button.new()
		b_guard.text = "🛡️ 架招防禦 (+20氣勢)"
		_style_button(b_guard)
		b_guard.pressed.connect(_do_guard)
		action_tabs_box.add_child(b_guard)

		var b_med := Button.new()
		b_med.text = "☯ 運功回氣" + ("(並切陰陽)" if mode == "duel" else "(+38內力)")
		_style_button(b_med)
		b_med.pressed.connect(_do_meditate)
		action_tabs_box.add_child(b_med)

		if mode == "team":
			var b_swap := Button.new()
			b_swap.text = "⇄ 換位（移至%s）" % ("後排" if actor["row"] == "front" else "前排")
			_style_button(b_swap)
			b_swap.pressed.connect(_do_swap_row)
			action_tabs_box.add_child(b_swap)
		else:
			var b_near := Button.new()
			b_near.text = "← 拉近身位"
			b_near.disabled = (duel_distance == 0)
			_style_button(b_near)
			b_near.pressed.connect(func(): _do_duel_move(-1))
			action_tabs_box.add_child(b_near)

			var b_far := Button.new()
			b_far.text = "→ 拉遠身位"
			b_far.disabled = (duel_distance == 2)
			_style_button(b_far)
			b_far.pressed.connect(func(): _do_duel_move(1))
			action_tabs_box.add_child(b_far)

		var b_pot := Button.new()
		b_pot.text = "💊 金創丹 (%d)" % potions
		b_pot.disabled = (potions <= 0)
		_style_button(b_pot)
		b_pot.pressed.connect(_do_potion)
		action_tabs_box.add_child(b_pot)

		var can_all_out := _can_all_out_attack()
		if can_all_out and mode == "team":
			var b_ao := Button.new()
			b_ao.text = "🔥 全隊圍攻！"
			_style_button(b_ao, Color("#4d251e"), COL_MOMENTUM, Color("#ffe9b5"))
			b_ao.pressed.connect(_do_all_out_attack)
			action_tabs_box.add_child(b_ao)

		var low_hp := true
		for e in units:
			if e["side"] == "enemy" and e["alive"] and e["hp"] > int(float(e["max_hp"]) * 0.35):
				low_hp = false
		if can_all_out or low_hp:
			var b_neg := Button.new()
			b_neg.text = "🕊️ 逼降談判"
			_style_button(b_neg, Color("#1f2e3a"), COL_YIN, Color("#c2e4ff"))
			b_neg.pressed.connect(_open_negotiate_modal)
			action_tabs_box.add_child(b_neg)

	# 武學卡片
	var enemies_unbroken: Array = []
	var enemies_broken: Array = []
	for e in units:
		if e["side"] == "enemy" and e["alive"]:
			if e["broken"]: enemies_broken.append(e)
			else: enemies_unbroken.append(e)

	for sid in actor["skills"]:
		var sk: Dictionary = SKILLS[sid]
		var usable := _can_use_skill(actor, sk)
		var eff_elem: String = actor["elem"] if sk["elem"] == "dynamic" else sk["elem"]
		var elem_name := "陽剛" if eff_elem == "yang" else ("陰柔" if eff_elem == "yin" else "純外功")
		var tags: Array = sk["tags"]

		var hint_tag := ""
		if tags.has("interrupt_charge"):
			for e in enemies_unbroken:
				if e["intent_revealed"] and e["current_intent"] != null and e["current_intent"]["type"] == "charge":
					hint_tag = "✓ 可拆蓄力！"
		elif tags.has("break_guard"):
			for e in enemies_unbroken:
				if e["intent_revealed"] and e["current_intent"] != null and e["current_intent"]["type"] == "counter":
					hint_tag = "✓ 可破架招！"
		elif tags.has("protect_back"):
			for e in enemies_unbroken:
				if e["intent_revealed"] and e["current_intent"] != null and e["current_intent"]["type"] == "backdive":
					hint_tag = "✓ 可擋切後排！"
		elif tags.has("interrupt_poison"):
			for e in enemies_unbroken:
				if e["intent_revealed"] and e["current_intent"] != null and e["current_intent"]["type"] == "poison":
					hint_tag = "✓ 可斷施毒！"
		elif tags.has("reveal"):
			for e in enemies_unbroken:
				if not e["intent_revealed"]:
					hint_tag = "✓ 可識破？意圖"

		if momentum_state["active"] and momentum_state["last_element"] != "" \
			and eff_elem != "outer" and eff_elem != momentum_state["last_element"] and not enemies_broken.is_empty():
			hint_tag = "⚡ 可觸發陰陽震盪！"

		var cost_txt := "耗氣勢%d" % sk["mom_cost"] if sk["mom_cost"] > 0 else "氣勢+%d" % sk["mom_gain"]
		var btn := Button.new()
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		btn.custom_minimum_size = Vector2(0, 96)
		btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
		btn.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		btn.disabled = not usable
		btn.text = "%s [%s・%s]\n%s | 內力%d | %s\n%s%s" % [
			sk["name"], sk["tier"], sk["weapon"], elem_name, _get_effective_mp(sk), cost_txt,
			sk["desc"], ("\n" + hint_tag) if hint_tag != "" else ""
		]
		var is_sel := (selected_skill_id == sid)
		_style_button(btn, Color("#3a3021") if is_sel else COL_CARD, COL_MOMENTUM if is_sel else COL_BORDER)
		btn.add_theme_font_size_override("font_size", 11)
		btn.pressed.connect(_on_skill_pressed.bind(sid))
		skills_grid.add_child(btn)


# ============================================================
#  特效、輔助與彈窗
# ============================================================
func _get_unit(uid: String) -> Dictionary:
	for u in units:
		if u["id"] == uid:
			return u
	return {}


func _wait_sec(sec: float) -> void:
	await get_tree().create_timer(sec / speed_mult).timeout


func _toggle_speed() -> void:
	speed_mult = 2.0 if speed_mult == 1.0 else 1.0
	btn_speed.text = "速度：2x" if speed_mult == 2.0 else "速度：1x"
	_style_button(btn_speed, Color("#3a3022") if speed_mult == 2.0 else COL_CARD, COL_GOLD if speed_mult == 2.0 else COL_BORDER)


func _toggle_ally_ai() -> void:
	ally_auto_ai = not ally_auto_ai
	btn_ally_ai.text = "隊友：自動 AI" if ally_auto_ai else "隊友：全手動"
	_style_button(btn_ally_ai, Color("#3a3022") if ally_auto_ai else COL_CARD, COL_GOLD if ally_auto_ai else COL_BORDER)


func _add_log(kind: String, text: String) -> void:
	var col := "#d7ccb9"
	if kind == "counter": col = "#9be3a8"
	elif kind == "break": col = "#ff9d94"
	elif kind == "yinyang": col = "#e2baff"
	elif kind == "enemy": col = "#f09992"
	elif kind == "system": col = "#f5dfad"
	log_rich.append_text("[color=%s]• %s[/color]\n" % [col, text])


func _animate_card(uid: String, anim: String) -> void:
	if not unit_card_nodes.has(uid):
		return
	var node: Control = unit_card_nodes[uid]
	if not is_instance_valid(node):
		return
	var orig := node.position
	var tw := create_tween()
	if anim == "shake":
		tw.tween_property(node, "position:x", orig.x - 7, 0.05)
		tw.tween_property(node, "position:x", orig.x + 7, 0.06)
		tw.tween_property(node, "position:x", orig.x - 4, 0.05)
		tw.tween_property(node, "position:x", orig.x, 0.05)
	elif anim == "lunge_right":
		tw.tween_property(node, "position:x", orig.x + 14, 0.08)
		tw.tween_property(node, "position:x", orig.x, 0.12)
	elif anim == "lunge_left":
		tw.tween_property(node, "position:x", orig.x - 14, 0.08)
		tw.tween_property(node, "position:x", orig.x, 0.12)


func _spawn_float(uid: String, text: String, col: Color) -> void:
	var lbl := Label.new()
	lbl.text = text
	lbl.add_theme_font_size_override("font_size", 16)
	lbl.add_theme_color_override("font_color", col)
	lbl.add_theme_color_override("font_outline_color", Color.BLACK)
	lbl.add_theme_constant_override("outline_size", 4)
	float_layer.add_child(lbl)

	var pos := size * 0.45
	if unit_card_nodes.has(uid) and is_instance_valid(unit_card_nodes[uid]):
		var rect: Rect2 = unit_card_nodes[uid].get_global_rect()
		pos = rect.position + Vector2(rect.size.x * 0.3, 12)
	lbl.global_position = pos

	var tw := create_tween().set_parallel(true)
	tw.tween_property(lbl, "global_position:y", pos.y - 42, 0.95)
	tw.tween_property(lbl, "modulate:a", 0.0, 0.95)
	tw.chain().tween_callback(lbl.queue_free)


func _flash_banner(title: String, sub: String) -> void:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", _make_style(Color(0.08, 0.07, 0.06, 0.94), COL_GOLD, 2, 8, 14))
	var vb := VBoxContainer.new()
	var t := Label.new()
	t.text = title
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	t.add_theme_font_size_override("font_size", 20)
	t.add_theme_color_override("font_color", Color("#ffe7ad"))
	var s := Label.new()
	s.text = sub
	s.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	s.add_theme_font_size_override("font_size", 12)
	s.add_theme_color_override("font_color", COL_TEXT)
	vb.add_child(t)
	vb.add_child(s)
	p.add_child(vb)
	float_layer.add_child(p)
	p.position = Vector2(size.x * 0.36 - 140, size.y * 0.34)
	p.custom_minimum_size = Vector2(360, 0)

	var tw := create_tween()
	tw.tween_interval(1.0 / speed_mult)
	tw.tween_property(p, "modulate:a", 0.0, 0.35)
	tw.tween_callback(p.queue_free)


func _show_modal(title: String, body: String, actions: Array) -> void:
	_clear_children(modal_content_box)
	var h := Label.new()
	h.text = title
	h.add_theme_font_size_override("font_size", 18)
	h.add_theme_color_override("font_color", Color("#f7e3ba"))
	modal_content_box.add_child(h)

	var p := Label.new()
	p.text = body
	p.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	p.add_theme_font_size_override("font_size", 13)
	p.add_theme_color_override("font_color", COL_TEXT)
	modal_content_box.add_child(p)

	for a in actions:
		var b := Button.new()
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		b.text = "%s\n%s" % [a["title"], a["sub"]]
		_style_button(b, COL_CARD, COL_BORDER)
		b.pressed.connect(a["cb"])
		modal_content_box.add_child(b)

	modal_backdrop.visible = true


func _close_modal() -> void:
	modal_backdrop.visible = false
