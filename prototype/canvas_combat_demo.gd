extends Control
## 戰鬥 Demo：黑風坡（程式繪製版）
## 規則依 design/combat.md：看破意圖 → 見招拆招 → 打出破綻 → 乘勢爆發。
## 試作中的調整（總編劇 2026-12-08 定案，尚未回寫設計文件）：
##   招式不分級，學到就能用，只看消耗；運功分常駐與觸發；
##   招架改為條件觸發（看得見、留有餘勢、招式接得住），分硬接、卸力、閃身、擋格；
##   護身改為全隊依關係與性格機率觸發，用護身者自己的招架方式擋。
##   全場破綻時：可全隊圍攻；或輪到的人出招不耗氣勢，並可傾勢（把身上氣勢全部灌進這一招，疊加傷害）；
##   地品以上武學依投入的氣勢變化招式型態與特效。（2026-12-08 試作，尚未拍板）
## 人物、場景、特效全部以程式繪製，不讀 art/ 任何素材。人物與地點為示範用佔位，不是正式設定。

signal choice_made(choice: Dictionary)
## 嵌入模式（setup 不為空）打完時發出：win／lose／draw
signal battle_finished(result: String)

const W := 1280.0
const H := 800.0
const HORIZON := 290.0
const HUD_Y := 624.0
const EL := {
	"yang": {"n": "陽", "c": Color("#f08a3c")},
	"yin": {"n": "陰", "c": Color("#6fb6ff")},
	"none": {"n": "外", "c": Color("#d6c8ae")},
}
## 招式：不分級，消耗決定能否使用
const SK := {
	"slash": {"grade": "黃中", "name": "斜劈", "el": "yang", "pow": 1.0, "reach": "melee", "gain": 1, "desc": "陽剛刀勁。不耗內力，累積一點氣勢。"},
	"cut": {"grade": "黃上", "name": "斷水", "el": "yang", "pow": 0.75, "reach": "melee", "mp": 8, "interrupt": true, "desc": "快刀截勢：打中蓄力中的敵人即打斷，算拆招成功。"},
	"huima": {"grade": "玄下", "name": "回馬刀", "el": "yang", "pow": 0.9, "reach": "melee", "mp": 10, "delay": 25.0, "desc": "一刀逼退，目標在行動軸上延後。"},
	"kaishan": {"grade": "玄中", "name": "開山", "el": "yang", "pow": 1.6, "reach": "melee", "mp": 15, "cost": 1, "stagger": 20.0, "desc": "大開大闔，動搖累積多。"},
	"split": {"grade": "地上", "name": "裂山", "el": "yang", "pow": 2.3, "reach": "melee", "mp": 25, "cost": 3, "desc": "重刀。打在破綻上，倍率越疊越狠。",
		"surge": [
			{"min": 3, "name": "裂山・地裂", "fx": "wave", "over": {"aoe": true, "splash": 0.6}, "desc": "刀氣貼地翻滾，主目標之外的敵人各吃六成",
				"line": "%s一刀劈進土裡，刀氣貼著地面翻滾出去。"},
			{"min": 5, "name": "裂山・開天", "fx": "pillar", "over": {"aoe": true, "splash": 1.0, "pow": 2.8, "quake": 40.0}, "desc": "全場敵人全額受刀，行動延後",
				"line": "%s把刀舉過頭頂，一刀從天上劈下來，整片坡地都震了一震。"},
		]},
	"stab": {"grade": "黃中", "name": "點梅", "el": "yin", "pow": 0.95, "reach": "melee", "gain": 1, "desc": "陰柔劍勁。不耗內力，累積一點氣勢。"},
	"pierce": {"grade": "玄下", "name": "穿雲", "el": "yin", "pow": 0.9, "reach": "melee", "mp": 10, "guard_break": true, "desc": "破防一刺：對架招中的敵人照常命中，算拆招成功。"},
	"triple": {"grade": "玄中", "name": "連環三劍", "el": "yin", "pow": 0.45, "hits": 3, "reach": "melee", "mp": 15, "cost": 1, "desc": "三劍連出。打在破綻上，每一劍都疊一次倍率。"},
	"fengxue": {"grade": "玄上", "name": "封穴", "el": "yin", "pow": 0.5, "reach": "melee", "mp": 12, "cost": 1, "delay": 40.0, "stagger": 10.0, "desc": "點中穴道，目標行動大幅延後。"},
	"snow": {"grade": "地上", "name": "寒江雪", "el": "yin", "pow": 2.1, "reach": "melee", "mp": 25, "cost": 3, "desc": "重劍。專收破綻。",
		"surge": [
			{"min": 3, "name": "寒江雪・千山", "fx": "snow", "over": {"hits": 3, "pow": 0.9}, "desc": "一劍化三劍，每劍都疊破綻倍率",
				"line": "%s劍尖一抖，三點寒光接連落下，像雪落在江面。"},
			{"min": 5, "name": "寒江雪・獨釣", "fx": "blizzard", "over": {"hits": 5, "pow": 0.75, "freeze": 60.0}, "desc": "五劍連落，全場敵人凍住，行動大幅延後",
				"line": "%s收劍立定，四下忽然下起雪來，雪停時她的劍已經回鞘。"},
		]},
	"stone": {"grade": "黃下", "name": "飛蝗石", "el": "none", "pow": 0.8, "reach": "ranged", "gain": 1, "desc": "暗器，打得到後排。不耗內力，累積一點氣勢。"},
	"read": {"grade": "黃上", "name": "識破", "kind": "reveal", "mp": 8, "cost": 1, "desc": "看穿敵方首領的弱點與虛招。虛招看穿了，才招架得住。"},
	"xiujian": {"grade": "黃上", "name": "袖箭", "el": "none", "pow": 1.1, "reach": "ranged", "mp": 6, "cost": 1, "interrupt": true, "desc": "機括袖箭，遠處也能打斷蓄力。"},
	"sz_chong": {"grade": "黃上", "name": "沖拳", "el": "none", "pow": 1.0, "reach": "melee", "gain": 1, "range": 0, "desc": "桑梓拳第一架。不耗氣勢，打中累積一點氣勢。"},
	"sz_jie": {"grade": "黃上", "name": "截拳", "el": "none", "pow": 0.6, "reach": "melee", "range": 0, "interrupt": true, "desc": "短打截住對方的勢頭：打中蓄力中的人就打斷他，算拆招。"},
	"sz_sao": {"grade": "黃上", "name": "掃腿", "el": "none", "pow": 0.8, "reach": "melee", "range": 0, "cost": 1, "delay": 25.0, "stagger": 10.0, "desc": "低掃下盤，對方行動延後。"},
	"sz_ding": {"grade": "黃上", "name": "頂心肘", "el": "none", "pow": 1.8, "reach": "melee", "range": 0, "cost": 2, "stagger": 20.0, "desc": "桑梓拳第五架，整個人撞進去。打在破綻上最狠。"},
	"plum": {"grade": "玄上", "name": "梅花鏢", "el": "none", "pow": 0.65, "reach": "ranged", "aoe": true, "mp": 20, "cost": 2, "desc": "一手五鏢，全體敵人各中一記。"},
}
## 內功與輕功：常駐效果可疊加；心法可在運功時單獨觸發
const ART := {
	"chiyang": {"name": "赤陽訣", "type": "心法", "passive": {"yang_pct": 0.10}, "parry": "hard", "p_desc": "陽剛招式威力 +10%；招架可硬接",
		"trigger": "灌勁", "t_desc": "內力 +20，下一招威力 ×1.5"},
	"tiegu": {"name": "鐵骨功", "type": "心法", "passive": {"dr": 0.10}, "parry": "hard", "p_desc": "受到傷害 -10%；招架可硬接",
		"trigger": "護體", "t_desc": "內力 +10，得 45 點護體真氣，吸收傷害到自己下次行動"},
	"tasha": {"name": "踏沙步", "type": "輕功", "passive": {"spd": 1.0}, "parry": "dodge", "p_desc": "速度 +1；招架可閃身"},
	"hantan": {"name": "寒潭心法", "type": "心法", "passive": {"yin_pct": 0.10}, "parry": "soft", "p_desc": "陰柔招式威力 +10%；招架可卸力",
		"trigger": "凝寒", "t_desc": "內力 +20，下一招命中時目標行動延後"},
	"qingxin": {"name": "清心訣", "type": "心法", "passive": {"mp_regen": 4}, "p_desc": "每次行動內力 +4",
		"trigger": "靜心", "t_desc": "內力 +45"},
	"liuyun": {"name": "流雲步", "type": "輕功", "passive": {"spd": 1.5}, "parry": "dodge", "p_desc": "速度 +1.5；招架可閃身"},
	"tuna": {"name": "吐納法", "type": "心法", "passive": {"mp_regen": 3}, "p_desc": "每次行動內力 +3",
		"trigger": "調息", "t_desc": "內力 +30，氣勢 +1"},
	"yanzi": {"name": "燕子翻", "type": "輕功", "passive": {"spd": 1.0}, "parry": "dodge", "p_desc": "速度 +1；招架可閃身"},
	"sangzi": {"name": "桑梓拳", "type": "拳", "passive": {}, "parry": "hard", "p_desc": "純外功；招架可硬接"},
}
## 教學戰敵人的招式。shout：宣告意圖時喊出來的話；hidden：意圖一律顯示「？」
const TUT_MOVES := {
	"punch": {"name": "揮拳", "icon": "拳", "pow": 1.0, "kind": "melee", "range": 0, "col": Color("#e8dcc4"), "line": "%s掄起拳頭砸向%s。"},
	"headbutt": {"name": "頭槌", "icon": "撞", "pow": 1.5, "heavy": true, "kind": "melee", "range": 0, "col": Color("#ff9a6a"), "danger": true, "line": "%s低頭一撞，直衝%s心口。"},
	"pounce_charge": {"name": "蹲身蓄力", "icon": "蓄", "charge": "pounce", "col": Color("#ff9a6a"), "line": "%s蹲下身子，兩腳在地上蹭了又蹭。"},
	"pounce": {"name": "飛撲", "icon": "撲", "pow": 2.0, "heavy": true, "kind": "melee", "range": 0, "col": Color("#ff5a4a"), "danger": true, "exhaust": true, "line": "%s整個人飛撲過來，要把%s壓在地上。"},
	"dirt": {"name": "撒土", "icon": "土", "pow": 0.45, "kind": "ranged", "range": -1, "hidden": true, "drain": 1, "col": Color("#c9a76a"), "line": "%s抓起一把土，劈頭蓋臉撒向%s。"},
	"pole_grab": {"name": "抄竹竿", "icon": "退", "move": 2, "col": Color("#9fd8b0"), "line": "%s往後一跳，從牆根抄起一根曬衣的竹竿。"},
	"pole": {"name": "竹竿戳", "icon": "竿", "pow": 1.1, "kind": "melee", "range": 2, "col": Color("#e8dcc4"), "line": "%s端著竹竿往%s身上戳。"},
	"spar": {"name": "直拳", "icon": "拳", "pow": 0.8, "kind": "melee", "range": 0, "col": Color("#e8dcc4"), "line": "%s擺好架子，一拳直直送向%s。"},
	"spar_heavy": {"name": "劈拳", "icon": "劈", "pow": 1.3, "heavy": true, "kind": "melee", "range": 0, "col": Color("#ff9a6a"), "danger": true, "line": "%s沉肩一拳劈下。"},
	"feint": {"name": "虛拳", "icon": "虛", "pow": 0.6, "kind": "melee", "range": 0, "hidden": true, "col": Color("#b39ddb"), "line": "%s手一晃，拳從另一邊來了。"},
}
## 招架方式
const PARRY := {
	"hard": {"name": "硬接", "desc": "兵器、拳腳，含蓄力重擊。傷害 ×0.6，對方動搖大增"},
	"soft": {"name": "卸力", "desc": "兵器、拳腳；重擊只卸一半。傷害 ×0.35（重擊 ×0.5），對方行動延後"},
	"dodge": {"name": "閃身", "desc": "單體攻擊（含暗器、箭）。完全閃開；範圍攻擊閃不掉"},
	"block": {"name": "擋格", "desc": "暗器、箭。打落來襲之物，傷害 ×0.4"},
}
## 傾勢：全場破綻時把身上氣勢全部灌進一招，每點氣勢增傷
const POUR_STEP := 0.4
const WEAPON_PARRY := {"darts": "block"}
const BOSS_CYCLE := ["strike", "charge", "stance", "dive", "strike", "dive", "charge", "stance"]
const IRON_CYCLE := ["combo", "knife", "charge", "stance", "aim", "combo", "knife", "stance", "charge", "aim"]
## 遭遇：heifeng＝黑風坡（同階戰，首領帶雜兵）；iron＝斷橋（首領戰，鐵面刀客）
@export var encounter := "heifeng"
const ROWX := {"ally": {"front": 470.0, "back": 290.0}, "enemy": {"front": 820.0, "back": 1010.0}}

class Fighter:
	var id := ""
	var name := ""
	var short := ""
	var side := "ally"
	var row := "front"
	var slot := 0
	var el := "none"
	var maxhp := 100
	var hp := 100
	var maxmp := 0
	var mp := 0
	var atk := 10.0
	var def := 0.0
	var spd := 10.0
	var mo := 0
	var ct := 0.0
	var alive := true
	var stagger := 0.0
	var stagger_max := 100.0
	var broken := 0
	var break_turns := 1
	var break_stacks := 0
	var stance := false
	var charging := false
	var intent := {}
	var intent_hidden := false
	var weak := ""
	var weak_known := false
	var revealed := false
	var elite := false
	var minion := false
	var ranged := false
	var seized := false
	var phase2 := false
	var skills: Array = []
	var arts: Array = []
	var bonds := {}
	var traits := {}
	var shield := 0
	var next_mult := 1.0
	var next_delay := 0.0
	var look := {}
	var px := 0.0
	var py := 0.0
	var hx := 0.0
	var hy := 0.0
	var phase := 0.0
	var anim := {}
	var flash := 0.0
	var fade := 1.0
	var fate := ""

# ---------- 狀態 ----------
var units: Array = []
var items := 3
var over := false
var auto_fate := ""
## 教學戰設定；空字典時是原本的黑風坡／斷橋 demo
var setup: Dictionary = {}
var result := ""
var dist := 0
var spar_count := 0
var coach_said := {}
var tut_hint := ""
var pour_on := false
var stats := {}
var log_lines: Array = []
var current = null
var chain = null
var boss_step := 0
var speed := 1.0
var gt := 0.0
var freeze_left := 0.0
var shake := 0.0
var fx: Array = []
var motes: Array = []
var leaves: Array = []
var targeting = null
var hover = null
var waiting_for := ""
var pending_actor = null
var menu_keys: Array = []
var auto_start := true
var font: SystemFont
var bubble_style: StyleBoxFlat
var card_style: StyleBoxFlat
var title_font: SystemFont
## 淡彩立繪（prototype/art/prologue-cast）：示範用選角，不代表正式設定
const CAST := {"hero": "player-m16", "shen": "qilian-sister", "qi": "sect-peer", "m1": "bandit", "m2": "guard", "arc": "straggler"}
const ART_H := 178.0
var art_cache := {}

# ---------- 節點 ----------
var backdrop: Node2D
var atmos_back: Node2D
var world: Node2D
var fx_add: Node2D
var over_layer: Node2D
var front: Node2D
var timeline_box: HBoxContainer
var log_box: VBoxContainer
var party_panel: Control
var menu_head: Label
var menu_sub: Label
var menu_grid: GridContainer
var desc_label: Label
var modal: Control
var speed_btn: Button

func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	font = SystemFont.new()
	font.font_names = PackedStringArray(["PingFang TC", "Heiti TC", "Microsoft JhengHei", "Noto Sans CJK TC", "Microsoft YaHei"])
	var th := Theme.new()
	th.default_font = font
	th.default_font_size = 15
	theme = th
	title_font = SystemFont.new()
	title_font.font_names = PackedStringArray(["Kaiti TC", "STKaiti", "BiauKai", "Songti TC", "PingFang TC"])
	bubble_style = _style(Color(0.063, 0.051, 0.043, 0.86), Color(0.78, 0.67, 0.47, 0.35), 13, 1)
	card_style = _style(Color(0.125, 0.11, 0.09, 0.92), Color(0.75, 0.63, 0.43, 0.22), 8, 1)
	for i in range(70):
		motes.append({"x": randf() * W, "y": 230.0 + randf() * 380.0, "s": 0.6 + randf() * 1.8, "v": 6.0 + randf() * 14.0, "p": randf() * 6.0})
	for i in range(14):
		leaves.append({"x": randf() * W, "y": randf() * H, "r": randf() * 6.0, "v": 20.0 + randf() * 30.0, "w": 0.5 + randf()})
	_build_layers()
	_build_ui()
	_new_state()
	render_all()
	_set_menu_head("準備", "")
	if auto_start:
		show_help(true)

# ============================================================
# 建立圖層與介面
# ============================================================
func _style(bg: Color, border: Color, radius := 8, bw := 1) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.border_color = border
	s.set_border_width_all(bw)
	s.set_corner_radius_all(radius)
	s.content_margin_left = 8
	s.content_margin_right = 8
	s.content_margin_top = 4
	s.content_margin_bottom = 4
	return s

func _layer(cb: Callable, additive := false) -> Node2D:
	var n := Node2D.new()
	if additive:
		var m := CanvasItemMaterial.new()
		m.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
		n.material = m
	add_child(n)
	n.draw.connect(cb.bind(n))
	return n

func _build_layers() -> void:
	backdrop = _layer(_draw_backdrop)
	atmos_back = _layer(_draw_atmos_back, true)
	world = _layer(_draw_world)
	fx_add = _layer(_draw_fx_add, true)
	world.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	fx_add.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	over_layer = _layer(_draw_over)
	front = _layer(_draw_front)
	var vig := TextureRect.new()
	var g := Gradient.new()
	g.offsets = PackedFloat32Array([0.0, 0.55, 1.0])
	g.colors = PackedColorArray([Color(0, 0, 0, 0), Color(0, 0, 0, 0), Color(0, 0, 0, 0.62)])
	var gt2 := GradientTexture2D.new()
	gt2.gradient = g
	gt2.fill = GradientTexture2D.FILL_RADIAL
	gt2.fill_from = Vector2(0.5, 0.42)
	gt2.fill_to = Vector2(1.08, 1.05)
	gt2.width = 256
	gt2.height = 160
	vig.texture = gt2
	vig.stretch_mode = TextureRect.STRETCH_SCALE
	vig.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	vig.position = Vector2.ZERO
	vig.size = Vector2(W, H)
	vig.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(vig)

func _label(text: String, size_px: int, col: Color, outline := 0) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size_px)
	l.add_theme_color_override("font_color", col)
	if outline > 0:
		l.add_theme_constant_override("outline_size", outline)
		l.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.9))
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l

func _plain_button(text: String, cb: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.focus_mode = Control.FOCUS_NONE
	b.add_theme_font_size_override("font_size", 13)
	b.add_theme_stylebox_override("normal", _style(Color(0.125, 0.11, 0.09, 0.85), Color("#4a3f31"), 4, 1))
	b.add_theme_stylebox_override("hover", _style(Color(0.2, 0.17, 0.14, 0.9), Color("#c9a35a"), 4, 1))
	b.add_theme_stylebox_override("pressed", _style(Color(0.2, 0.17, 0.14, 0.9), Color("#c9a35a"), 4, 1))
	b.pressed.connect(cb)
	return b

func _build_ui() -> void:
	timeline_box = HBoxContainer.new()
	timeline_box.position = Vector2(16, 12)
	timeline_box.size = Vector2(W - 32, 54)
	timeline_box.add_theme_constant_override("separation", 6)
	timeline_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(timeline_box)

	var top := HBoxContainer.new()
	top.position = Vector2(16, 76)
	top.add_theme_constant_override("separation", 6)
	add_child(top)
	speed_btn = _plain_button("速度 1×", _toggle_speed)
	top.add_child(speed_btn)
	if setup.is_empty():
		top.add_child(_plain_button("說明", _on_help))
		top.add_child(_plain_button("重來", _restart))

	log_box = VBoxContainer.new()
	log_box.position = Vector2(W - 330, 80)
	log_box.size = Vector2(314, 300)
	log_box.add_theme_constant_override("separation", 2)
	log_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(log_box)

	var hud := Panel.new()
	hud.position = Vector2(0, HUD_Y)
	hud.size = Vector2(W, H - HUD_Y)
	var hs := StyleBoxFlat.new()
	hs.bg_color = Color(0.04, 0.035, 0.03, 0.94)
	hs.border_color = Color(0.75, 0.63, 0.43, 0.18)
	hs.border_width_top = 1
	hud.add_theme_stylebox_override("panel", hs)
	add_child(hud)

	party_panel = Control.new()
	party_panel.position = Vector2(16, 6)
	party_panel.size = Vector2(612, H - HUD_Y - 12)
	party_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	party_panel.draw.connect(_draw_party)
	hud.add_child(party_panel)

	var menu := PanelContainer.new()
	menu.position = Vector2(640, 10)
	menu.size = Vector2(W - 656, H - HUD_Y - 20)
	menu.add_theme_stylebox_override("panel", _style(Color(0.125, 0.11, 0.09, 0.92), Color(0.75, 0.63, 0.43, 0.22), 8, 1))
	hud.add_child(menu)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 5)
	menu.add_child(v)
	var head := HBoxContainer.new()
	menu_head = _label("", 15, Color("#e8d5a8"))
	menu_sub = _label("", 12, Color("#a89b85"))
	var sp := Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(menu_head)
	head.add_child(sp)
	head.add_child(menu_sub)
	v.add_child(head)
	menu_grid = GridContainer.new()
	menu_grid.columns = 4
	menu_grid.add_theme_constant_override("h_separation", 6)
	menu_grid.add_theme_constant_override("v_separation", 6)
	v.add_child(menu_grid)
	desc_label = _label("", 12, Color("#b8ab95"))
	desc_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	desc_label.custom_minimum_size = Vector2(580, 0)
	v.add_child(desc_label)

	modal = Control.new()
	modal.position = Vector2.ZERO
	modal.size = Vector2(W, H)
	modal.mouse_filter = Control.MOUSE_FILTER_STOP
	modal.visible = false
	add_child(modal)

func _set_menu_head(title: String, sub: String) -> void:
	menu_head.text = title
	menu_sub.text = sub

func _clear_menu(columns := 4) -> void:
	for c in menu_grid.get_children():
		menu_grid.remove_child(c)
		c.queue_free()
	menu_grid.columns = columns
	menu_keys = []
	desc_label.text = ""

func _menu_button(title: String, sub: String, el: String, enabled: bool, cb: Callable, desc := "", hot := false) -> Button:
	var b := Button.new()
	b.custom_minimum_size = Vector2(136 if menu_grid.columns == 4 else 184, 44)
	b.disabled = not enabled
	b.focus_mode = Control.FOCUS_NONE
	var border := Color("#ffb347") if hot else Color("#4a3f31")
	b.add_theme_stylebox_override("normal", _style(Color("#2b2620"), border, 6, 1))
	b.add_theme_stylebox_override("hover", _style(Color("#3a3228"), Color("#c9a35a"), 6, 1))
	b.add_theme_stylebox_override("pressed", _style(Color("#3a3228"), Color("#c9a35a"), 6, 1))
	b.add_theme_stylebox_override("disabled", _style(Color("#2b2620"), Color("#4a3f31"), 6, 1))
	if not enabled:
		b.modulate = Color(1, 1, 1, 0.38)
	if EL.has(el):
		var strip := ColorRect.new()
		strip.color = EL[el].c
		strip.position = Vector2(0, 3)
		strip.size = Vector2(3, 38)
		strip.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.add_child(strip)
	var t := _label(title, 15, Color("#efe6d4"))
	t.position = Vector2(10, 2)
	b.add_child(t)
	var s := _label(sub, 11, Color("#a89b85"))
	s.position = Vector2(10, 24)
	b.add_child(s)
	var k := _label(str(menu_keys.size() + 1), 10, Color("#6f6352"))
	k.position = Vector2(b.custom_minimum_size.x - 14, 2)
	b.add_child(k)
	b.pressed.connect(cb)
	if desc != "":
		b.mouse_entered.connect(func(): desc_label.text = desc)
	menu_grid.add_child(b)
	menu_keys.append(cb if enabled else Callable())
	return b

# ============================================================
# 戰鬥資料
# ============================================================
func _mk(d: Dictionary) -> Fighter:
	var f := Fighter.new()
	for k in d:
		f.set(k, d[k])
	f.hp = f.maxhp
	f.mp = f.maxmp
	f.phase = randf() * 10.0
	return f

func _new_state() -> void:
	if not setup.is_empty():
		_setup_state()
		return
	# 關係：好感、情意、恩（角色對對方）；性格：heart 負＝情、正＝冷；temper 負＝靜、正＝烈（設計總綱 3.2、5.1）
	units = [
		_mk({"id": "hero", "name": "主角", "short": "主", "side": "ally", "row": "front", "slot": 0, "el": "yang", "maxhp": 240, "maxmp": 80, "atk": 32.0, "def": 8.0, "spd": 11.0,
			"skills": ["slash", "cut", "huima", "kaishan", "split"], "arts": ["chiyang", "tiegu", "tasha"],
			"bonds": {"shen": {"haogan": 60, "qingyi": 30, "en": 0}, "qi": {"haogan": 50, "qingyi": 0, "en": 0}},
			"traits": {"heart": -30, "temper": 20},
			"look": {"robe": Color("#35506e"), "robe2": Color("#1b2a3c"), "pants": Color("#22262c"), "sash": Color("#d0a24c"), "weapon": "dao", "hair": "bun", "skin": Color("#e4c6a2")}}),
		_mk({"id": "shen", "name": "沈青", "short": "沈", "side": "ally", "row": "front", "slot": 1, "el": "yin", "maxhp": 200, "maxmp": 90, "atk": 30.0, "def": 6.0, "spd": 12.5,
			"skills": ["stab", "pierce", "triple", "fengxue", "snow"], "arts": ["hantan", "qingxin", "liuyun"],
			"bonds": {"hero": {"haogan": 55, "qingyi": 35, "en": 20}, "qi": {"haogan": 15, "qingyi": 0, "en": 0}},
			"traits": {"heart": 40, "temper": -40},
			"look": {"robe": Color("#ece7dd"), "robe2": Color("#9fb0c2"), "pants": Color("#59606b"), "sash": Color("#4f86b4"), "weapon": "jian", "hair": "long", "skin": Color("#ecd2b4")}}),
		_mk({"id": "qi", "name": "小七", "short": "七", "side": "ally", "row": "back", "slot": 0, "el": "none", "maxhp": 170, "maxmp": 70, "atk": 28.0, "def": 5.0, "spd": 10.0,
			"skills": ["stone", "read", "xiujian", "plum"], "arts": ["tuna", "yanzi"],
			"bonds": {"hero": {"haogan": 70, "qingyi": 0, "en": 60}, "shen": {"haogan": 30, "qingyi": 0, "en": 0}},
			"traits": {"heart": -50, "temper": 50},
			"look": {"robe": Color("#6b5640"), "robe2": Color("#3a2f24"), "pants": Color("#3b3530"), "sash": Color("#a8412f"), "weapon": "darts", "hair": "tie", "skin": Color("#d9b48c"), "small": 0.92}}),
	]
	if encounter == "iron":
		units.append(_mk({"id": "boss", "name": "鐵面刀客", "short": "鐵", "side": "enemy", "row": "front", "slot": 0, "elite": true, "maxhp": 1000, "atk": 102.0, "def": 8.0, "spd": 12.5,
			"weak": "none", "stagger_max": 220.0, "break_turns": 1,
			"look": {"robe": Color("#3b4148"), "robe2": Color("#16191d"), "pants": Color("#15171a"), "sash": Color("#7d8a96"), "weapon": "guitou", "hair": "mask", "skin": Color("#c9a27c"), "big": 1.32}}))
	else:
		units.append_array([
			_mk({"id": "boss", "name": "黑風寨主", "short": "寨", "side": "enemy", "row": "front", "slot": 1, "elite": true, "maxhp": 640, "atk": 76.0, "def": 6.0, "spd": 11.5,
			"weak": "yin", "stagger_max": 160.0, "break_turns": 1,
			"look": {"robe": Color("#47302b"), "robe2": Color("#1d1412"), "pants": Color("#1c1a18"), "sash": Color("#9a2a20"), "weapon": "guitou", "hair": "hat", "skin": Color("#c99c74"), "big": 1.2}}),
			_mk({"id": "m1", "name": "嘍囉甲", "short": "甲", "side": "enemy", "row": "front", "slot": 0, "minion": true, "maxhp": 130, "atk": 48.0, "def": 3.0, "spd": 11.0,
			"stagger_max": 70.0, "break_turns": 1,
			"look": {"robe": Color("#575038"), "robe2": Color("#2a2619"), "pants": Color("#2b2720"), "sash": Color("#7a2c22"), "weapon": "dao2", "hair": "band", "skin": Color("#cfa27a")}}),
			_mk({"id": "m2", "name": "嘍囉乙", "short": "乙", "side": "enemy", "row": "front", "slot": 2, "minion": true, "maxhp": 130, "atk": 48.0, "def": 3.0, "spd": 11.5,
			"stagger_max": 70.0, "break_turns": 1,
			"look": {"robe": Color("#4d4a3c"), "robe2": Color("#24221a"), "pants": Color("#2b2720"), "sash": Color("#7a2c22"), "weapon": "dao2", "hair": "band", "skin": Color("#c79a70")}}),
			_mk({"id": "arc", "name": "寨中弓手", "short": "弓", "side": "enemy", "row": "back", "slot": 0, "minion": true, "ranged": true, "maxhp": 110, "atk": 50.0, "def": 2.0, "spd": 12.0,
			"stagger_max": 70.0, "break_turns": 1,
			"look": {"robe": Color("#3f4a3a"), "robe2": Color("#1f261d"), "pants": Color("#24271f"), "sash": Color("#6b5a2a"), "weapon": "bow", "hair": "band", "skin": Color("#cfa27a"), "small": 0.95}}),
		])
	for u in units:
		var cid: String = CAST.get(u.id, "")
		if u.id == "boss":
			cid = "old-soldier" if encounter == "iron" else "bandit-chief"
		if cid != "":
			u.look["art"] = cid
	items = 3
	over = false
	auto_fate = ""
	stats = _blank_stats()
	log_lines = []
	current = null
	chain = null
	boss_step = 0
	for u in units:
		u.ct = randf() * 15.0
		if u.side == "ally" and encounter == "heifeng":
			u.ct += 30.0  # 地圖先手示範：偷襲成功
	layout(true)
	pick_boss_intent(get_unit("boss"))

func _blank_stats() -> Dictionary:
	return {"parry": 0, "parry_break": 0, "protect": 0, "reson": 0, "kills": 0, "spares": 0, "actions": 0, "hero_actions": 0, "chain_max": 0, "breaks": 0, "taken": 0, "raw": 0, "healed": 0, "enemy_attacks": 0, "pour": 0, "surge": 0, "free": 0, "interrupts": 0, "hidden_hits": 0}

## 教學戰：由外部（序章切片）給定雙方與台詞
func _setup_state() -> void:
	encounter = setup.get("encounter", "tutorial")
	units = []
	for d in setup.allies:
		units.append(_mk(d))
	var ed: Dictionary = setup.enemy.duplicate()
	ed["id"] = "boss"
	ed["side"] = "enemy"
	ed["row"] = "front"
	units.append(_mk(ed))
	items = setup.get("items", 0)
	over = false
	auto_fate = "spare"
	stats = _blank_stats()
	log_lines = []
	current = null
	chain = null
	boss_step = 0
	dist = 0
	spar_count = 0
	coach_said = {}
	result = ""
	for u in units:
		u.ct = randf() * 10.0 + (20.0 if u.side == "ally" else 0.0)
	layout(true)
	pick_boss_intent(get_unit("boss"))

## 教學台詞：每個時機只說一次；說話的人頭上冒對話框，並寫進紀錄
func coach(key: String) -> void:
	var lines: Dictionary = setup.get("coach", {})
	if not lines.has(key) or coach_said.has(key):
		return
	coach_said[key] = true
	var c: Array = lines[key]
	var who = get_unit(c[0]) if c[0] != "" else null
	if who == null:
		for u in units:
			if u.name == c[0]:
				who = u
	var pos := Vector2(W / 2.0, 300.0) if who == null else Vector2(who.px, who.py - fig_top(who) - 56.0)
	if c[1] != "":
		fx = fx.filter(func(f): return f.k != "say")
		fx.append({"k": "say", "pos": pos, "text": c[1], "t0": gt, "life": 3.4})
		add_log(("%s：「%s」" % [who.name, c[1]]) if who != null else c[1])
	if c.size() > 2:
		tut_hint = c[2]
		if desc_label != null:
			desc_label.text = "【教學】" + tut_hint

func get_unit(id: String):
	for u in units:
		if u.id == id:
			return u
	return null

func allies() -> Array:
	return units.filter(func(u): return u.side == "ally" and u.alive)

func enemies() -> Array:
	return units.filter(func(u): return u.side == "enemy" and u.alive)

func living() -> Array:
	return units.filter(func(u): return u.alive)

func _pick(arr: Array):
	return null if arr.is_empty() else arr[randi() % arr.size()]

# ---------- 常駐效果 ----------
func passive(u: Fighter, key: String) -> float:
	var total := 0.0
	for a in u.arts:
		total += float(ART[a].passive.get(key, 0.0))
	return total

func speed_of(u: Fighter) -> float:
	return u.spd + passive(u, "spd")

## 招架方式的優先順序：兵器自帶的（暗器擋格）優先，其次照內功、輕功的順序
func parry_order(u: Fighter) -> Array:
	var out: Array = []
	var w: String = u.look.get("weapon", "")
	if WEAPON_PARRY.has(w):
		out.append(WEAPON_PARRY[w])
	for a in u.arts:
		var p: String = ART[a].get("parry", "")
		if p != "" and not out.has(p):
			out.append(p)
	return out

func parry_applies(m: String, atk: Dictionary) -> bool:
	match m:
		"hard", "soft":
			return atk.kind == "melee"
		"dodge":
			return not atk.aoe
		"block":
			return atk.kind == "ranged"
	return false

## 招架條件：① 看得見（非虛招）② 留有餘勢（≥1 氣勢）③ 招式接得住
func pick_parry(u: Fighter, atk: Dictionary) -> String:
	if atk.hidden or u.mo < 1:
		return ""
	for m in parry_order(u):
		if parry_applies(m, atk):
			return m
	return ""

## 給介面用：這一招能不能接、為什麼不能
func parry_preview(u: Fighter, atk: Dictionary) -> String:
	if atk.hidden:
		return "虛招，接不住"
	for m in parry_order(u):
		if parry_applies(m, atk):
			if u.mo < 1:
				return "沒留氣勢，接不住"
			return "可" + PARRY[m].name
	return "招式接不住"

func protect_chance(pr: Fighter, t: Fighter, atk: Dictionary) -> float:
	var b: Dictionary = pr.bonds.get(t.id, {})
	var rel: float = (float(b.get("haogan", 0)) * 0.4 + float(b.get("qingyi", 0)) * 0.6 + float(b.get("en", 0)) * 0.5) / 100.0
	var p := 0.05 + rel * 0.45
	p += -float(pr.traits.get("heart", 0)) / 100.0 * 0.15   # 重情者容易出手
	p += float(pr.traits.get("temper", 0)) / 100.0 * 0.10   # 性烈者容易衝動
	if t.hp < t.maxhp * 0.35:
		p += 0.15
	if atk.heavy:
		p += 0.10
	if pr.hp < pr.maxhp * 0.3:
		p -= 0.20
	return clampf(p, 0.0, 0.9)

func can_reach_protect(pr: Fighter, t: Fighter) -> bool:
	return pr.row == "front" or t.row == pr.row or parry_order(pr).has("dodge")

func layout(snap := false) -> void:
	for side in ["ally", "enemy"]:
		var side_units: Array = units.filter(func(u): return u.side == side and u.alive)
		if not side_units.is_empty() and not side_units.any(func(u): return u.row == "front"):
			for u in side_units:
				u.row = "front"
			if not snap:
				add_log("前排已倒，後排頂了上來。" if side == "ally" else "敵方前排已空，後排被逼上前。")
		for row in ["front", "back"]:
			var m: Array = side_units.filter(func(u): return u.row == row)
			m.sort_custom(func(a, b): return a.slot < b.slot)
			var ys: Array = [490.0] if m.size() == 1 else ([432.0, 548.0] if m.size() == 2 else [405.0, 490.0, 575.0])
			for i in range(m.size()):
				var u: Fighter = m[i]
				u.hx = ROWX[side][row] + (ys[i] - 490.0) * (1.05 if setup.is_empty() and side == "enemy" else 0.8) * (-1.0 if side == "ally" else 1.0)
				if not setup.is_empty():
					u.hx += (-60.0 + dist * 120.0) if side == "enemy" else (60.0 - dist * 40.0)
				u.hy = ys[i]
				if snap:
					u.px = u.hx
					u.py = u.hy

func scale_of(u: Fighter) -> float:
	return (0.8 + (u.py - 390.0) / 190.0 * 0.3) * float(u.look.get("big", 1.0)) * float(u.look.get("small", 1.0))

func hit_pt(u: Fighter) -> Vector2:
	return Vector2(u.px, u.py - fig_top(u) * 0.46)

## 腳底到頭頂的高度
func fig_top(u: Fighter) -> float:
	return (ART_H if not art_of(u).is_empty() else 112.0) * scale_of(u)

func art_of(u: Fighter) -> Dictionary:
	var id: String = u.look.get("art", "")
	if id == "":
		return {}
	return art_tex(id)

## 讀立繪：裁掉透明邊、縮到戰場用的大小，另裁一張圓形頭像給行動軸
func art_tex(id: String) -> Dictionary:
	if art_cache.has(id):
		return art_cache[id]
	var out := {}
	var path := ProjectSettings.globalize_path("res://art/prologue-cast/%s/portrait.png" % id)
	if FileAccess.file_exists(path):
		var img := Image.load_from_file(path)
		if img != null and not img.is_empty():
			img.convert(Image.FORMAT_RGBA8)
			img = img.get_region(img.get_used_rect())
			var head := _head_crop(img)
			var th := 460
			var tw := int(round(img.get_width() * float(th) / img.get_height()))
			img.resize(tw, th, Image.INTERPOLATE_LANCZOS)
			img.generate_mipmaps()
			out = {"tex": ImageTexture.create_from_image(img), "aspect": float(tw) / th, "w": tw, "h": th, "head": ImageTexture.create_from_image(head)}
	art_cache[id] = out
	return out

func _head_crop(img: Image) -> Image:
	var iw := img.get_width()
	var ih := img.get_height()
	var minx := iw
	var maxx := 0
	for y in range(0, int(ih * 0.09), 3):
		for x in range(0, iw, 3):
			if img.get_pixel(x, y).a > 0.5:
				minx = mini(minx, x)
				maxx = maxi(maxx, x)
	var cx := (minx + maxx) / 2 if maxx > minx else iw / 2
	var sz := mini(int(ih * 0.25), iw)
	var head := img.get_region(Rect2i(clampi(cx - sz / 2, 0, iw - sz), int(ih * 0.01), sz, sz))
	head.resize(72, 72, Image.INTERPOLATE_LANCZOS)
	for y in range(72):
		for x in range(72):
			var d := Vector2(x - 35.5, y - 35.5).length()
			var c := head.get_pixel(x, y)
			c.a *= clampf(35.0 - d, 0.0, 1.0)
			head.set_pixel(x, y, c)
	return head

# ---------- 行動軸 ----------
func advance_timeline() -> Fighter:
	var best: Fighter = null
	var bt := INF
	for u in living():
		var t: float = (100.0 - u.ct) / speed_of(u)
		if t < bt:
			bt = t
			best = u
	for u in living():
		u.ct += bt * speed_of(u)
	best.ct -= 100.0
	return best

func preview_order(n: int) -> Array:
	var arr: Array = []
	for u in living():
		arr.append({"u": u, "ct": u.ct, "s": speed_of(u)})
	var out: Array = []
	while out.size() < n and not arr.is_empty():
		var best = null
		var bt := INF
		for o in arr:
			var t: float = (100.0 - o.ct) / o.s
			if t < bt:
				bt = t
				best = o
		for o in arr:
			o.ct += bt * o.s
		best.ct -= 100.0
		out.append(best.u)
	return out

func render_all() -> void:
	_render_timeline()
	party_panel.queue_redraw()

func _chip(u: Fighter, now: bool, sub: String) -> void:
	var p := PanelContainer.new()
	var st := _style(Color(0.08, 0.067, 0.055, 0.8), Color(0.75, 0.63, 0.43, 0.25), 20, 1)
	if now:
		st.border_color = Color("#e8c06a")
		st.set_border_width_all(2)
		if sub != "":
			st.bg_color = Color(0.35, 0.2, 0.04, 0.88)
	st.content_margin_left = 4
	p.add_theme_stylebox_override("panel", st)
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 6)
	p.add_child(h)
	var art := art_of(u)
	var ring := Color("#b9cde0") if u.side == "ally" else Color("#a8463a")
	if not art.is_empty():
		var ip := Panel.new()
		ip.custom_minimum_size = Vector2(34, 34)
		ip.add_theme_stylebox_override("panel", _style(Color(0.93, 0.89, 0.8) if u.side == "ally" else Color(0.82, 0.7, 0.62), ring, 17, 2))
		ip.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var tr := TextureRect.new()
		tr.texture = art.head
		tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tr.stretch_mode = TextureRect.STRETCH_SCALE
		tr.flip_h = u.side == "enemy"
		tr.position = Vector2(1, 1)
		tr.size = Vector2(32, 32)
		tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
		ip.add_child(tr)
		h.add_child(ip)
	else:
		var ic := _label(u.short, 15, Color("#111") if u.side == "ally" else Color.WHITE)
		ic.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		ic.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		ic.custom_minimum_size = Vector2(30, 30)
		ic.add_theme_stylebox_override("normal", _style(ring, Color(0, 0, 0, 0), 15, 0))
		h.add_child(ic)
	h.add_child(_label(u.name, 13, Color("#efe6d4")))
	if sub != "":
		h.add_child(_label(sub, 11, Color("#ffb347")))
	if u.broken > 0:
		h.add_child(_label("破綻", 11, Color("#e07a5f")))
	timeline_box.add_child(p)

func _render_timeline() -> void:
	for c in timeline_box.get_children():
		timeline_box.remove_child(c)
		c.queue_free()
	timeline_box.add_child(_label("行動軸", 12, Color("#b9a98c")))
	if current != null:
		_chip(current, true, "乘勢" if chain != null and chain.len > 0 else "")
	for u in preview_order(8):
		_chip(u, false, "")

func add_log(t: String) -> void:
	log_lines.append(t)
	if log_lines.size() > 9:
		log_lines.pop_front()
	for c in log_box.get_children():
		log_box.remove_child(c)
		c.queue_free()
	for i in range(log_lines.size()):
		var l := _label(log_lines[i], 13, Color("#efe6d4"), 4)
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.custom_minimum_size = Vector2(314, 0)
		l.modulate.a = 0.45 if i < log_lines.size() - 4 else 0.95
		log_box.add_child(l)

# ============================================================
# 時間
# ============================================================
func wait(ms: float) -> void:
	await get_tree().create_timer(ms / 1000.0 / speed).timeout

func hit_stop(ms: float) -> void:
	freeze_left = maxf(freeze_left, ms / 1000.0 / speed)

func _toggle_speed() -> void:
	speed = 2.0 if speed == 1.0 else (3.0 if speed == 2.0 else 1.0)
	speed_btn.text = "速度 %d×" % int(speed)

func _process(delta: float) -> void:
	var d := minf(delta, 0.05)
	if freeze_left > 0.0:
		freeze_left -= d
		d = 0.0
	else:
		d *= speed
	gt += d
	for u in units:
		if u.alive:
			var k := minf(1.0, d * 6.0)
			u.px += (u.hx - u.px) * k
			u.py += (u.hy - u.py) * k
		if u.flash > 0.0:
			u.flash = maxf(0.0, u.flash - d * 4.0)
		if not u.alive and u.fade > 0.45:
			u.fade -= d * 0.6
	shake *= pow(0.001, d)
	for i in range(fx.size() - 1, -1, -1):
		if gt - fx[i].t0 >= fx[i].life:
			fx.remove_at(i)
	for m in motes:
		m.x -= m.v * d * 0.6
		if m.x < -10.0:
			m.x = W + 10.0
	for l in leaves:
		l.x -= l.v * d
		l.y += (l.v * 0.4 + sin(gt * 2.0 + l.r) * 20.0) * d
		l.r += d * l.w * 3.0
		if l.x < -20.0 or l.y > HUD_Y + 20.0:
			l.x = W + 20.0 + randf() * 200.0
			l.y = randf() * 300.0
	var off := Vector2.ZERO
	if shake > 0.3:
		off = Vector2(randf() - 0.5, randf() - 0.5) * shake
	for n in [world, fx_add, over_layer]:
		n.position = off
	for n in [atmos_back, world, fx_add, over_layer, front]:
		n.queue_redraw()

# ============================================================
# 繪圖工具
# ============================================================
func _q(pts: PackedVector2Array, c: Vector2, e: Vector2, n := 6) -> void:
	var s: Vector2 = pts[pts.size() - 1]
	for i in range(1, n + 1):
		var t := float(i) / n
		pts.append(s.lerp(c, t).lerp(c.lerp(e, t), t))

func _ellipse(c: Vector2, rx: float, ry: float, n := 28) -> PackedVector2Array:
	var p := PackedVector2Array()
	for i in range(n):
		var a := TAU * i / n
		p.append(c + Vector2(cos(a) * rx, sin(a) * ry))
	return p

func _arc_poly(c: Vector2, r: float, a0: float, a1: float, n := 14) -> PackedVector2Array:
	var p := PackedVector2Array()
	for i in range(n + 1):
		var a := lerpf(a0, a1, float(i) / n)
		p.append(c + Vector2(cos(a), sin(a)) * r)
	return p

func _vgrad(L: CanvasItem, rect: Rect2, top: Color, bot: Color) -> void:
	L.draw_polygon(PackedVector2Array([rect.position, Vector2(rect.end.x, rect.position.y), rect.end, Vector2(rect.position.x, rect.end.y)]),
		PackedColorArray([top, top, bot, bot]))

func _grad_poly(L: CanvasItem, pts: PackedVector2Array, a: Color, b: Color, from: Vector2, to: Vector2) -> void:
	var cols := PackedColorArray()
	var dirv := to - from
	var len2 := maxf(1.0, dirv.length_squared())
	for p in pts:
		var t := clampf((p - from).dot(dirv) / len2, 0.0, 1.0)
		cols.append(a.lerp(b, t))
	L.draw_polygon(pts, cols)

func _glow(L: CanvasItem, c: Vector2, r: float, col: Color, layers := 5) -> void:
	for i in range(layers):
		var k := 1.0 - float(i) / layers
		L.draw_circle(c, r * k, Color(col, col.a / layers))

func _text(L: CanvasItem, pos: Vector2, t: String, size_px: int, col: Color, align := HORIZONTAL_ALIGNMENT_CENTER, outline := 0) -> void:
	var w := 700.0
	var x := pos.x - w / 2.0
	if align == HORIZONTAL_ALIGNMENT_LEFT:
		x = pos.x
		w = -1.0
	var p := Vector2(x, pos.y + size_px * 0.36)
	if outline > 0:
		L.draw_string_outline(font, p, t, align, w, size_px, outline, Color(0, 0, 0, 0.85 * col.a))
	L.draw_string(font, p, t, align, w, size_px, col)

func _ttext(L: CanvasItem, pos: Vector2, t: String, size_px: int, col: Color, outline := 0) -> void:
	var p := Vector2(pos.x - 350.0, pos.y + size_px * 0.36)
	if outline > 0:
		L.draw_string_outline(title_font, p, t, HORIZONTAL_ALIGNMENT_CENTER, 700.0, size_px, outline, Color(0, 0, 0, 0.85 * col.a))
	L.draw_string(title_font, p, t, HORIZONTAL_ALIGNMENT_CENTER, 700.0, size_px, col)

func _poly_line(L: CanvasItem, pts: PackedVector2Array, col: Color, w: float) -> void:
	L.draw_polyline(pts, col, w, true)
	if w >= 4.0:
		L.draw_circle(pts[0], w / 2.0, col)
		L.draw_circle(pts[pts.size() - 1], w / 2.0, col)

# ============================================================
# 繪圖：背景（只畫一次，Godot 會快取繪圖指令）
# ============================================================
func _draw_backdrop(L: Node2D) -> void:
	if setup.get("scene", "") != "":
		_draw_village(L, setup.scene)
		return
	var R := RandomNumberGenerator.new()
	R.seed = 7
	var stops := [[0.0, Color("#1d2236")], [0.45, Color("#4a3a4e")], [0.8, Color("#c06a45")], [1.0, Color("#e8a060")]]
	var sky_h := HORIZON + 60.0
	for i in range(stops.size() - 1):
		_vgrad(L, Rect2(0, stops[i][0] * sky_h, W, (stops[i + 1][0] - stops[i][0]) * sky_h + 1), stops[i][1], stops[i + 1][1])
	var sun := Vector2(640, HORIZON - 40)
	_glow(L, sun, 300, Color(0.94, 0.55, 0.31, 0.5), 12)
	_glow(L, sun, 90, Color(1.0, 0.85, 0.6, 0.9), 8)
	L.draw_circle(sun, 22, Color(1.0, 0.93, 0.78, 0.95))
	for i in range(14):
		var y := 60.0 + R.randf() * 170.0
		var x := R.randf() * W
		var w := 160.0 + R.randf() * 280.0
		var c := Color(0.24, 0.18, 0.27) if R.randf() < 0.5 else Color(0.9, 0.59, 0.43)
		L.draw_colored_polygon(_ellipse(Vector2(x, y), w, 6.0 + R.randf() * 8.0), Color(c, 0.1 + R.randf() * 0.12))
	var layers := [
		[HORIZON - 10.0, 95.0, Color("#6b5368"), 0.55, 0.012],
		[HORIZON + 5.0, 75.0, Color("#4b3b4e"), 0.75, 0.018],
		[HORIZON + 22.0, 55.0, Color("#2f2833"), 0.9, 0.025],
		[HORIZON + 38.0, 30.0, Color("#1f1c20"), 1.0, 0.04],
	]
	for li in range(layers.size()):
		var Ly: Array = layers[li]
		var base: float = Ly[0]
		var amp: float = Ly[1]
		var rough: float = Ly[4]
		var off := R.randf() * 1000.0
		var pts := PackedVector2Array()
		var x := 0.0
		while x <= W:
			var n := sin((x + off) * rough) * 0.5 + sin((x + off) * rough * 2.3 + 1.7) * 0.3 + sin((x + off) * rough * 5.1) * 0.12
			var peak := pow(absf(sin((x + off * 2.0) * rough * 0.45)), 2.2)
			pts.append(Vector2(x, base - (n * 0.5 + 0.5) * amp * 0.6 - peak * amp * 0.7))
			x += 8.0
		pts.append(Vector2(W, base + 60.0))
		pts.append(Vector2(0, base + 60.0))
		L.draw_colored_polygon(pts, Color(Ly[2], Ly[3]))
		_vgrad(L, Rect2(0, base - 30.0, W, 50.0), Color(0.86, 0.55, 0.39, 0.0), Color(0.78, 0.47, 0.35, 0.28 - li * 0.05))
	for i in range(70):
		var x := R.randf() * W
		var h := 14.0 + R.randf() * 26.0
		var y := HORIZON + 28.0 + R.randf() * 14.0
		var col := Color(0.08, 0.06, 0.08, 0.6 + R.randf() * 0.4)
		for k in range(4):
			var w := h * 0.45 * (1.0 - k * 0.2)
			var yy := y - k * h * 0.24
			L.draw_colored_polygon(PackedVector2Array([Vector2(x - w, yy), Vector2(x + w, yy), Vector2(x, yy - h * 0.4)]), col)
	var g0 := HORIZON + 34.0
	_vgrad(L, Rect2(0, g0, W, 120), Color("#5a4636"), Color("#4a3a2c"))
	_vgrad(L, Rect2(0, g0 + 120, W, 200), Color("#4a3a2c"), Color("#2f261d"))
	_vgrad(L, Rect2(0, g0 + 320, W, H - g0 - 320), Color("#2f261d"), Color("#17130f"))
	for i in range(8):
		L.draw_colored_polygon(_ellipse(Vector2(640, g0 + 70), 520.0 * (1.0 - i * 0.11), 150.0 * (1.0 - i * 0.11)), Color(1.0, 0.67, 0.4, 0.035))
	_grad_poly(L, PackedVector2Array([Vector2(560, g0), Vector2(720, g0), Vector2(1150, H), Vector2(130, H)]),
		Color(0.63, 0.47, 0.33, 0.35), Color(0.43, 0.33, 0.24, 0.25), Vector2(0, g0), Vector2(0, H))
	for i in range(1000):
		var y := g0 + 2.0 + pow(R.randf(), 0.7) * (H - g0 - 2.0)
		var x := R.randf() * W
		var dd := (y - HORIZON) / (H - HORIZON)
		if R.randf() < 0.6:
			var col := Color((90 + R.randf() * 50) / 255.0, (90 + R.randf() * 40) / 255.0, (50 + R.randf() * 20) / 255.0, 0.25 + dd * 0.4)
			for k in range(3):
				L.draw_line(Vector2(x + k * 2, y), Vector2(x + k * 2 + (R.randf() - 0.5) * 5, y - (3 + R.randf() * 8) * (0.4 + dd)), col, 1.0)
		else:
			var col := Color((120 + R.randf() * 60) / 255.0, (100 + R.randf() * 50) / 255.0, (80 + R.randf() * 40) / 255.0, 0.25 + dd * 0.35)
			L.draw_colored_polygon(_ellipse(Vector2(x, y), (1 + R.randf() * 3) * (0.5 + dd), (0.6 + R.randf()) * (0.5 + dd), 8), col)
	for k in [-1.0, 1.0]:
		var pts := PackedVector2Array([Vector2(640 + k * 30, g0)])
		_q(pts, Vector2(640 + k * 120, 540), Vector2(640 + k * 260, H), 16)
		L.draw_polyline(pts, Color(0.12, 0.09, 0.06, 0.25), 3.0, true)
	if encounter == "iron":
		_draw_bridge(L)
	for i in range(9 if encounter == "heifeng" else 0):
		var x := 1080.0 + i * 22.0
		var y := 362.0 + (i % 2) * 4.0
		var h := 40.0 + (i % 3) * 6.0
		L.draw_rect(Rect2(x - 3, y - h, 6, h), Color("#2a1e16"))
		L.draw_rect(Rect2(x - 3, y - h, 2, h), Color(1.0, 0.75, 0.47, 0.25))
	if encounter == "heifeng":
		L.draw_rect(Rect2(1078, 334, 200, 5), Color("#21170f"))
		L.draw_rect(Rect2(1147, 212, 6, 150), Color("#2a1e16"))
		L.draw_rect(Rect2(1147, 212, 2, 150), Color(1.0, 0.75, 0.47, 0.25))
	for r in [[70.0, 410.0, 90.0, 70.0], [150.0, 425.0, 50.0, 32.0], [1230.0, 610.0, 80.0, 50.0]]:
		var x: float = r[0]
		var y: float = r[1]
		var w: float = r[2]
		var h: float = r[3]
		var pts := PackedVector2Array([Vector2(x - w, y)])
		_q(pts, Vector2(x - w * 0.9, y - h * 0.9), Vector2(x - w * 0.2, y - h), 8)
		_q(pts, Vector2(x + w * 0.7, y - h * 0.95), Vector2(x + w, y), 8)
		_grad_poly(L, pts, Color("#6d5c4c"), Color("#2a221b"), Vector2(x - w, y - h), Vector2(x + w, y))

## 序章教學戰的場景：yard 鄭家院子；tree 鎮口老槐樹下
func _draw_village(L: Node2D, kind: String) -> void:
	var R := RandomNumberGenerator.new()
	R.seed = 11
	var season: String = setup.get("season", "spring")
	var sky_top := Color("#8fb4cf") if season != "autumn" else Color("#c9a27a")
	var sky_bot := Color("#e9e2c8") if season != "autumn" else Color("#f0d2a0")
	_vgrad(L, Rect2(0, 0, W, HORIZON + 40), sky_top, sky_bot)
	for i in range(8):
		L.draw_colored_polygon(_ellipse(Vector2(R.randf() * W, 60 + R.randf() * 140), 120 + R.randf() * 160, 10 + R.randf() * 8), Color(1, 1, 1, 0.35))
	var hill := PackedVector2Array()
	var x := 0.0
	while x <= W:
		hill.append(Vector2(x, HORIZON - 20.0 - (sin(x * 0.006 + 1.3) * 0.5 + 0.5) * 50.0))
		x += 16.0
	hill.append(Vector2(W, HORIZON + 40))
	hill.append(Vector2(0, HORIZON + 40))
	L.draw_colored_polygon(hill, Color("#7d9a7a") if season == "spring" else (Color("#a08a5a") if season == "autumn" else Color("#6f8a64")))
	var g0 := HORIZON + 20.0
	_vgrad(L, Rect2(0, g0, W, H - g0), Color("#b89a72"), Color("#6d5843"))
	# 房舍
	var houses := [[90.0, 200.0], [300.0, 150.0], [980.0, 190.0], [1170.0, 140.0]] if kind == "tree" else [[60.0, 520.0]]
	for hdef in houses:
		var hx: float = hdef[0]
		var hw: float = hdef[1]
		var hy := g0 + 6.0
		var hh := hw * (0.42 if kind == "tree" else 0.3)
		L.draw_rect(Rect2(hx, hy - hh, hw, hh), Color("#d9ccb0"))
		L.draw_rect(Rect2(hx, hy - hh, hw, 6), Color("#8a7a60"))
		L.draw_colored_polygon(PackedVector2Array([Vector2(hx - 18, hy - hh), Vector2(hx + hw * 0.5, hy - hh - hw * 0.22), Vector2(hx + hw + 18, hy - hh)]), Color("#3f4548"))
		L.draw_rect(Rect2(hx + hw * 0.42, hy - hh * 0.62, hw * 0.16, hh * 0.62), Color("#5a4632"))
	if kind == "yard":
		# 院牆與柴堆
		L.draw_rect(Rect2(0, g0 - 70, W, 70), Color("#cdbf9f"))
		L.draw_rect(Rect2(0, g0 - 78, W, 10), Color("#4a4f52"))
		for i in range(14):
			L.draw_rect(Rect2(i * 92.0, g0 - 70, 2, 70), Color(0, 0, 0, 0.06))
		for i in range(18):
			L.draw_rect(Rect2(1060 + (i % 6) * 26.0, g0 + 60 - (i / 6) * 14.0, 24, 12), Color("#7a5a3a"))
		L.draw_colored_polygon(_ellipse(Vector2(640, g0 + 190), 230, 60, 40), Color(0.35, 0.27, 0.18, 0.25))
		L.draw_arc(Vector2(640, g0 + 190), 230, 0, TAU, 60, Color(0.25, 0.2, 0.14, 0.0), 1.0)
		var ring := _ellipse(Vector2(640, g0 + 190), 230, 60, 48)
		ring.append(ring[0])
		L.draw_polyline(ring, Color(0.3, 0.22, 0.14, 0.5), 2.0, true)
	else:
		# 老槐樹
		var tx := 640.0
		var ty := g0 + 10.0
		_grad_poly(L, PackedVector2Array([Vector2(tx - 34, ty), Vector2(tx - 20, ty - 150), Vector2(tx + 16, ty - 150), Vector2(tx + 40, ty)]), Color("#5a4632"), Color("#3a2c1e"), Vector2(tx - 30, 0), Vector2(tx + 30, 0))
		var leaf := Color("#5f8a4c") if season == "spring" else (Color("#c08a3a") if season == "autumn" else Color("#4f7a40"))
		for i in range(26):
			var a := R.randf() * TAU
			var r := R.randf() * 150.0
			L.draw_circle(Vector2(tx + cos(a) * r * 1.4, ty - 210 + sin(a) * r * 0.55), 40 + R.randf() * 26, Color(leaf, 0.85).darkened(R.randf() * 0.25))
	for i in range(600):
		var yy := g0 + pow(R.randf(), 0.7) * (H - g0)
		var xx := R.randf() * W
		L.draw_line(Vector2(xx, yy), Vector2(xx + (R.randf() - 0.5) * 4, yy - 3 - R.randf() * 6), Color(0.35, 0.3, 0.2, 0.25), 1.0)

func _draw_bridge(L: Node2D) -> void:
	# 遠處斷橋：兩座橋墩、半截橋面、垂下的斷索
	var y0 := HORIZON + 40.0
	for x in [1010.0, 1190.0]:
		L.draw_colored_polygon(PackedVector2Array([Vector2(x - 16, y0), Vector2(x + 16, y0), Vector2(x + 11, y0 - 70), Vector2(x - 11, y0 - 70)]), Color("#2a2420"))
		L.draw_rect(Rect2(x - 11, y0 - 70, 4, 70), Color(1.0, 0.75, 0.47, 0.18))
	L.draw_colored_polygon(PackedVector2Array([Vector2(960, y0 - 72), Vector2(1080, y0 - 72), Vector2(1096, y0 - 64), Vector2(960, y0 - 64)]), Color("#3a2f26"))
	L.draw_colored_polygon(PackedVector2Array([Vector2(1170, y0 - 72), Vector2(1280, y0 - 72), Vector2(1280, y0 - 64), Vector2(1158, y0 - 66)]), Color("#3a2f26"))
	for i in range(3):
		var pts := PackedVector2Array([Vector2(1094 - i * 6, y0 - 66)])
		_q(pts, Vector2(1104 - i * 4, y0 - 30), Vector2(1100 - i * 8, y0 - 5 + i * 6), 10)
		L.draw_polyline(pts, Color(0.12, 0.09, 0.07, 0.8), 1.5, true)

# ============================================================
# 繪圖：動態氣氛
# ============================================================
func _draw_atmos_back(L: Node2D) -> void:
	for i in range(4):
		var x0 := 560.0 + i * 60.0
		var a := 0.035 + sin(gt * 0.4 + i) * 0.015
		var pts := PackedVector2Array([Vector2(x0, HORIZON - 40), Vector2(x0 + 30, HORIZON - 40), Vector2(x0 - 120 + i * 140, HUD_Y), Vector2(x0 - 330 + i * 140, HUD_Y)])
		L.draw_polygon(pts, PackedColorArray([Color(1, 0.75, 0.47, a), Color(1, 0.75, 0.47, a), Color(1, 0.75, 0.47, 0), Color(1, 0.75, 0.47, 0)]))
	for i in range(5):
		var y := 330.0 + i * 22.0
		var x := fmod(gt * (8.0 + i * 3.0) + i * 300.0, W + 600.0) - 300.0
		for k in range(4):
			L.draw_colored_polygon(_ellipse(Vector2(x, y), 300.0 * (1.0 - k * 0.22), 50.0 * (1.0 - k * 0.22), 20), Color(0.86, 0.67, 0.55, 0.025))
	for m in motes:
		var a := 0.25 + sin(gt * 2.0 + m.p) * 0.2
		L.draw_circle(Vector2(m.x, m.y + sin(gt + m.p) * 4.0), m.s, Color(1, 0.82, 0.6, maxf(0.0, a)))

func _draw_flag(L: Node2D) -> void:
	var x := 1153.0
	var y := 214.0
	var pts := PackedVector2Array()
	for i in range(13):
		var t := i / 12.0
		pts.append(Vector2(x + t * 92.0, y + sin(gt * 3.0 + t * 4.0) * 6.0 * t))
	for i in range(12, -1, -1):
		var t := i / 12.0
		pts.append(Vector2(x + t * 92.0, y + 56.0 + sin(gt * 3.0 + t * 4.0 + 0.6) * 6.0 * t))
	_grad_poly(L, pts, Color("#2a0f0c"), Color("#5a1a14"), Vector2(x, y), Vector2(x + 92, y + 56))
	_text(L, Vector2(x + 46, y + 28 + sin(gt * 3.0 + 2.0) * 3.0), "黑風", 24, Color(0.94, 0.82, 0.67, 0.8))

func _draw_front(L: Node2D) -> void:
	for l in leaves:
		var sy: float = sin(l.r * 1.3)
		var xf := Transform2D(l.r, Vector2(l.x, l.y)) * Transform2D.IDENTITY.scaled(Vector2(1.0, maxf(0.15, absf(sy))))
		L.draw_set_transform_matrix(xf)
		L.draw_colored_polygon(_ellipse(Vector2.ZERO, 5, 2.4, 10), Color(0.59, 0.27, 0.14, 0.8))
	L.draw_set_transform_matrix(Transform2D.IDENTITY)
	for i in range(26):
		var x := i * 52.0 - 10.0
		var h := 30.0 + (i * 37 % 23)
		for k in range(3):
			var pts := PackedVector2Array([Vector2(x - 20 - k * 4, HUD_Y + 4)])
			_q(pts, Vector2(x + sin(gt + i) * 6.0, HUD_Y - h - 30.0 + k * 6), Vector2(x + 25 + k * 4, HUD_Y + 4), 8)
			L.draw_colored_polygon(pts, Color(0.05, 0.04, 0.03, 0.35))
	if chain != null and chain.len > 0:
		L.draw_rect(Rect2(0, 0, W, HUD_Y), Color(1.0, 0.59, 0.16, 0.06 + sin(gt * 4.0) * 0.025))

# ============================================================
# 繪圖：人物
# ============================================================
func _ease(t: float) -> float:
	return 1.0 - pow(1.0 - t, 3.0)

func set_anim(u: Fighter, type: String, dur_ms: float, data := {}) -> void:
	var a := {"type": type, "t0": gt, "dur": dur_ms / 1000.0}
	a.merge(data)
	u.anim = a

func _pose(u: Fighter) -> Dictionary:
	var p := {"dx": 0.0, "dy": 0.0, "lean": 0.0, "arm": -0.35, "wpn": -1.0, "down": 0.0}
	var dir := 1.0 if u.side == "ally" else -1.0
	if u.charging:
		p.arm = -2.5; p.wpn = -2.9; p.lean = -0.08; p.dy = sin(gt * 30.0) * 0.8
	if u.stance:
		p.arm = -0.9; p.wpn = -1.55; p.lean = 0.05
	var a: Dictionary = u.anim
	if not a.is_empty():
		var k := minf(1.0, (gt - float(a.t0)) / float(a.dur))
		if k >= 1.0 and a.type != "down":
			u.anim = {}
		match a.type:
			"lunge":
				var tx: float = a.tx - u.px
				var ty: float = a.ty - u.py
				var m := 0.0
				if k < 0.42: m = _ease(k / 0.42)
				elif k < 0.62: m = 1.0
				else: m = 1.0 - _ease((k - 0.62) / 0.38)
				p.dx = tx * m
				p.dy = ty * m - sin(minf(1.0, k / 0.42) * PI) * 18.0
				if k < 0.42:
					p.arm = -2.4; p.wpn = -2.8; p.lean = 0.15
				elif k < 0.7:
					var s := minf(1.0, (k - 0.42) / 0.12)
					p.arm = -2.4 + s * 3.1; p.wpn = -2.8 + s * 3.6; p.lean = 0.3
				else:
					p.arm = 0.4; p.wpn = 0.6
			"throw":
				var s := sin(minf(1.0, k) * PI)
				p.dx = 14.0 * s * dir; p.arm = -1.8 + k * 2.4; p.wpn = -1.4 + k * 2.0; p.lean = 0.15 * s
			"hit":
				var s := 1.0 - k
				p.dx = -16.0 * s * dir + sin(k * 40.0) * 3.0 * s; p.lean = -0.3 * s
			"parry":
				var s := sin(minf(1.0, k) * PI)
				p.arm = -0.9; p.wpn = -1.55; p.lean = -0.1 * s; p.dx = -6.0 * s * dir
			"dodge":
				var s := sin(minf(1.0, k) * PI)
				p.dx = -46.0 * s * dir; p.dy = -10.0 * s; p.lean = -0.25 * s
			"cast":
				p.arm = -1.6; p.wpn = -2.0; p.dy = -sin(k * PI) * 6.0
			"down":
				p.down = minf(1.0, k)
	if not u.alive and a.is_empty():
		p.down = 1.0
	return p

var _ga := 1.0
func _a(c: Color) -> Color:
	return Color(c, c.a * _ga)

func _fighter_xf(u: Fighter, p: Dictionary) -> Transform2D:
	var s := scale_of(u)
	var dir := 1.0 if u.side == "ally" else -1.0
	var base := Vector2(u.px + p.dx, u.py + p.dy * (1.0 if p.dy < 0.0 else 0.5))
	var xf := Transform2D(0.0, base) * Transform2D.IDENTITY.scaled(Vector2(s * dir, s))
	if p.down > 0.0:
		xf = xf * Transform2D(0.0, Vector2(0, -4)) * Transform2D(-1.45 * p.down, Vector2.ZERO) * Transform2D(0.0, Vector2(-8.0 * p.down, 0))
	return xf * Transform2D(p.lean, Vector2.ZERO)

func _sprite_xf(u: Fighter, p: Dictionary) -> Transform2D:
	var dir := 1.0 if u.side == "ally" else -1.0
	var base := Vector2(u.px + p.dx, u.py + p.dy * (1.0 if p.dy < 0.0 else 0.5))
	var rot: float = p.lean * 0.45 * dir - 1.4 * p.down * dir
	var breath := 1.0 + sin(gt * 2.2 + u.phase) * 0.012
	if u.charging:
		base.x += sin(gt * 40.0) * 1.5
	return Transform2D(rot, base) * Transform2D.IDENTITY.scaled(Vector2(dir, breath))

func _sprite_rect(u: Fighter, art: Dictionary) -> Rect2:
	var h := ART_H * scale_of(u)
	var w: float = h * art.aspect
	return Rect2(-w / 2.0, -h, w, h)

func _draw_sprite(L: Node2D, u: Fighter, art: Dictionary, p: Dictionary) -> void:
	var s := scale_of(u)
	var al: float = u.fade if p.down > 0.0 else 1.0
	var base := Vector2(u.px + p.dx, u.py + p.dy * (1.0 if p.dy < 0.0 else 0.5))
	var lift := clampf(-p.dy / 30.0, 0.0, 1.0)
	L.draw_set_transform(base - Vector2(0, p.dy) if p.dy < 0.0 else base, 0.0, Vector2(1.0, 0.26))
	for i in range(4):
		L.draw_circle(Vector2.ZERO, 46.0 * s * (1.0 - i * 0.2) * (1.0 - lift * 0.3), Color(0, 0, 0, 0.14 * al))
	L.draw_set_transform_matrix(_sprite_xf(u, p))
	var r := _sprite_rect(u, art)
	var tex: Texture2D = art.tex
	# 墨色描邊：讓淡彩人物從背景浮出來
	var ink := Color(0.06, 0.04, 0.03, 0.42 * al)
	for o in [Vector2(-2, 0), Vector2(2, 0), Vector2(0, -2), Vector2(0, 2)]:
		L.draw_texture_rect(tex, Rect2(r.position + o, r.size), false, ink)
	var mod := Color(1, 1, 1, al)
	if u.broken > 0 and u.alive:
		mod = Color(1.0, 0.9 + sin(gt * 8.0) * 0.05, 0.86, al)
	elif u.charging:
		mod = Color(1.0, 0.93, 0.9, al)
	elif not u.alive:
		mod = Color(0.7, 0.68, 0.66, al)
	L.draw_texture_rect(tex, r, false, mod)
	L.draw_set_transform_matrix(Transform2D.IDENTITY)

func _draw_fighter(L: Node2D, u: Fighter) -> void:
	var art := art_of(u)
	if not art.is_empty():
		_draw_sprite(L, u, art, _pose(u))
		return
	var lk: Dictionary = u.look
	var s := scale_of(u)
	var p := _pose(u)
	_ga = u.fade if p.down > 0.0 else 1.0
	var breath := sin(gt * 2.2 + u.phase) * 1.1
	var base := Vector2(u.px + p.dx, u.py + p.dy * (1.0 if p.dy < 0.0 else 0.5))
	L.draw_set_transform(base, 0.0, Vector2(1.0, 0.26))
	for i in range(4):
		L.draw_circle(Vector2.ZERO, 44.0 * s * (1.0 - i * 0.2), Color(0, 0, 0, 0.13))
	var xf := _fighter_xf(u, p)
	L.draw_set_transform_matrix(xf)
	var robe: Color = lk.robe
	var robe2: Color = lk.robe2
	var skin: Color = lk.skin
	var sash: Color = lk.sash
	var rim := Color(1, 0.78, 0.55, 0.55) if u.side == "ally" else Color(1, 0.67, 0.43, 0.45)
	var step := sin(gt * 2.0 + u.phase) * 0.5
	L.draw_colored_polygon(PackedVector2Array([Vector2(-6, -36), Vector2(-13, -2), Vector2(-6, -2), Vector2(2, -36)]), _a(lk.pants))
	L.draw_colored_polygon(PackedVector2Array([Vector2(2, -36), Vector2(12 + step, -2), Vector2(19 + step, -2), Vector2(9, -36)]), _a(lk.pants))
	L.draw_rect(Rect2(-15, -4, 10, 4), _a(Color("#111")))
	L.draw_rect(Rect2(11 + step, -4, 11, 4), _a(Color("#111")))
	_poly_line(L, PackedVector2Array([Vector2(-6, -66 + breath), Vector2(-14, -44 + breath)]), _a(robe2), 7.0)
	var tail := PackedVector2Array([Vector2(-8, -46)])
	_q(tail, Vector2(-20, -40 + sin(gt * 4.0 + u.phase) * 4.0), Vector2(-30 + sin(gt * 3.0 + u.phase) * 3.0, -30 + sin(gt * 5.0) * 3.0), 8)
	L.draw_polyline(tail, _a(sash), 3.0, true)
	var sw1 := sin(gt * 3.0 + u.phase) * 1.5
	var sw2 := sin(gt * 3.0 + u.phase + 1.0) * 1.5
	var pts := PackedVector2Array([Vector2(-12, -72 + breath)])
	_q(pts, Vector2(-16, -55), Vector2(-12, -46))
	_q(pts, Vector2(-24, -28), Vector2(-22 + sw1, -12))
	pts.append(Vector2(-2, -16))
	pts.append(Vector2(4, -30))
	pts.append(Vector2(8, -14))
	pts.append(Vector2(22 + sw2, -13))
	_q(pts, Vector2(18, -30), Vector2(11, -46))
	_q(pts, Vector2(15, -58), Vector2(12, -72 + breath))
	_q(pts, Vector2(0, -77 + breath), Vector2(-11.5, -72.3 + breath), 5)
	pts.remove_at(pts.size() - 1)
	_grad_poly(L, pts, _a(robe), _a(robe2), Vector2(-20, -80), Vector2(20, -10))
	var rim_pts := PackedVector2Array([Vector2(12, -72 + breath)])
	_q(rim_pts, Vector2(15, -58), Vector2(11, -46))
	_q(rim_pts, Vector2(18, -30), Vector2(22 + sw2, -13))
	L.draw_polyline(rim_pts, _a(rim), 1.5, true)
	L.draw_polyline(PackedVector2Array([Vector2(-6, -73 + breath), Vector2(4, -54), Vector2(9, -71 + breath)]), _a(Color(0.94, 0.9, 0.82, 0.7)), 1.6, true)
	L.draw_rect(Rect2(-12, -49, 24, 6), _a(sash))
	var hc := Vector2(2, -85 + breath)
	L.draw_rect(Rect2(-1, -78 + breath, 6, 6), _a(skin))
	L.draw_circle(hc, 10, _a(skin))
	L.draw_colored_polygon(_arc_poly(hc + Vector2(-3, 1), 9, PI * 0.5, PI * 1.5), _a(Color(0, 0, 0, 0.18)))
	var dark := _a(Color("#1a1512"))
	L.draw_rect(Rect2(hc.x + 4, hc.y - 2, 3, 2), dark)
	match lk.hair:
		"bun":
			L.draw_colored_polygon(_arc_poly(hc + Vector2(-1, -3), 10.5, PI * 1.05, PI * 1.95), dark)
			L.draw_circle(hc + Vector2(-5, -13), 5, dark)
			L.draw_rect(Rect2(hc.x - 8, hc.y - 14, 6, 2), _a(sash))
		"long":
			L.draw_colored_polygon(_arc_poly(hc + Vector2(-1, -3), 10.5, PI * 1.0, PI * 1.95), dark)
			var hp := PackedVector2Array([hc + Vector2(-10, -4)])
			_q(hp, hc + Vector2(-18, 20), hc + Vector2(-16 + sin(gt * 3.0 + u.phase) * 3.0, 34))
			hp.append(hc + Vector2(-8, 18))
			hp.append(hc + Vector2(-4, 0))
			L.draw_colored_polygon(hp, dark)
			L.draw_line(hc + Vector2(-9, -8), hc + Vector2(-20, -2 + sin(gt * 4.0) * 2.0), _a(Color("#4f86b4")), 2.0)
		"tie":
			L.draw_colored_polygon(_arc_poly(hc + Vector2(-1, -3), 10.5, PI * 1.05, PI * 1.95), dark)
			var tp := PackedVector2Array([hc + Vector2(-8, -8)])
			_q(tp, hc + Vector2(-22, -6 + sin(gt * 5.0) * 2.0), hc + Vector2(-24, 6))
			tp.append(hc + Vector2(-9, -3))
			L.draw_colored_polygon(tp, dark)
		"band":
			L.draw_colored_polygon(_arc_poly(hc + Vector2(-1, -3), 10.5, PI * 1.05, PI * 1.95), dark)
			L.draw_rect(Rect2(hc.x - 11, hc.y - 7, 22, 3), _a(sash))
			L.draw_colored_polygon(PackedVector2Array([hc + Vector2(-10, -6), hc + Vector2(-20, -2 + sin(gt * 5.0 + u.phase) * 3.0), hc + Vector2(-18, 2)]), _a(sash))
		"mask":
			L.draw_colored_polygon(_arc_poly(hc + Vector2(-1, -3), 10.5, PI * 1.0, PI * 1.95), dark)
			L.draw_circle(hc + Vector2(-5, -12), 4.5, dark)
			var mk := PackedVector2Array([hc + Vector2(-2, -7), hc + Vector2(11, -6), hc + Vector2(11, 6), hc + Vector2(5, 10), hc + Vector2(-2, 8)])
			_grad_poly(L, mk, _a(Color("#c8ccd0")), _a(Color("#5d636a")), hc + Vector2(-2, -7), hc + Vector2(11, 8))
			L.draw_rect(Rect2(hc.x + 4, hc.y - 2, 5, 1.6), _a(Color("#101214")))
			L.draw_line(hc + Vector2(2, -6), hc + Vector2(6, 9), _a(Color(0.1, 0.1, 0.1, 0.6)), 1.0)
		"twin":
			L.draw_colored_polygon(_arc_poly(hc + Vector2(-1, -3), 10.5, PI * 1.05, PI * 1.95), dark)
			L.draw_circle(hc + Vector2(-8, -10), 4.5, dark)
			L.draw_circle(hc + Vector2(4, -12), 4.5, dark)
		"messy":
			L.draw_colored_polygon(_arc_poly(hc + Vector2(-1, -3), 11.5, PI * 0.95, PI * 2.0), dark)
			for j in range(5):
				var a := PI * (1.1 + j * 0.2)
				L.draw_line(hc + Vector2(cos(a), sin(a)) * 9.0, hc + Vector2(cos(a), sin(a)) * 15.0, dark, 3.0)
		"hat":
			L.draw_colored_polygon(_arc_poly(hc + Vector2(-1, -2), 10.5, PI, TAU), dark)
			var hp2 := PackedVector2Array([hc + Vector2(-27, -6), hc + Vector2(0, -22), hc + Vector2(27, -6)])
			_q(hp2, hc + Vector2(0, -9), hc + Vector2(-26, -6.2), 6)
			hp2.remove_at(hp2.size() - 1)
			_grad_poly(L, hp2, _a(Color("#6e5a3a")), _a(Color("#2e2418")), hc + Vector2(-26, -20), hc + Vector2(26, -6))
			L.draw_line(hc + Vector2(0, -22), hc + Vector2(27, -6), _a(Color(1, 0.78, 0.55, 0.4)), 1.0)
			L.draw_colored_polygon(PackedVector2Array([hc + Vector2(0, 4), hc + Vector2(9, 3), hc + Vector2(4, 13)]), dark)
	var sh := Vector2(6, -68 + breath)
	var hand := sh + Vector2(cos(p.arm), sin(p.arm)) * 22.0
	var elbow := sh + Vector2(cos(p.arm + 0.9), sin(p.arm + 0.9)) * 12.0 + Vector2(0, 6)
	_poly_line(L, PackedVector2Array([sh, elbow, hand]), _a(robe), 7.0)
	L.draw_circle(hand, 3.6, _a(skin))
	L.draw_set_transform_matrix(xf * Transform2D(p.wpn + PI / 2.0, hand))
	_draw_weapon(L, lk.weapon)
	L.draw_set_transform_matrix(Transform2D.IDENTITY)
	_ga = 1.0

func _draw_weapon(L: Node2D, kind: String) -> void:
	var s1 := _a(Color("#f4f2ee"))
	var s2 := _a(Color("#5f666e"))
	match kind:
		"dao", "dao2":
			var len := 48.0 if kind == "dao" else 38.0
			L.draw_rect(Rect2(-1.8, 0, 3.6, 11), _a(Color("#2b1d12")))
			L.draw_rect(Rect2(-5, -2, 10, 3), _a(Color("#c9a050")))
			var b := PackedVector2Array([Vector2(-2.5, -2)])
			_q(b, Vector2(-4, -len * 0.6), Vector2(4, -len))
			_q(b, Vector2(5, -len * 0.5), Vector2(4, -2.5))
			_grad_poly(L, b, s1, s2, Vector2(-4, 0), Vector2(4, 0))
		"jian":
			L.draw_rect(Rect2(-1.5, 0, 3, 11), _a(Color("#20252b")))
			L.draw_rect(Rect2(-6, -2, 12, 2.5), _a(Color("#c0c8d0")))
			_grad_poly(L, PackedVector2Array([Vector2(-1.8, -2), Vector2(-1.8, -54), Vector2(0, -60), Vector2(1.8, -54), Vector2(1.8, -2)]), s1, s2, Vector2(-2, 0), Vector2(2, 0))
			var t := PackedVector2Array([Vector2(0, 11)])
			_q(t, Vector2(-4 + sin(gt * 4.0) * 3.0, 20), Vector2(-2, 28))
			L.draw_polyline(t, _a(Color("#4f86b4")), 1.5, true)
		"guitou":
			L.draw_rect(Rect2(-2.2, 0, 4.4, 18), _a(Color("#2b1d12")))
			L.draw_rect(Rect2(-7, -3, 14, 4), _a(Color("#5a4a2a")))
			var b := PackedVector2Array([Vector2(-3, -3), Vector2(-5, -50)])
			_q(b, Vector2(4, -70), Vector2(12, -60))
			_q(b, Vector2(10, -30), Vector2(4, -3.5))
			_grad_poly(L, b, _a(Color("#d8d4cc")), _a(Color("#4b4f55")), Vector2(-8, 0), Vector2(10, 0))
			L.draw_arc(Vector2(0, -38), 3, 0, TAU, 12, _a(Color("#c9a050")), 1.5)
		"darts":
			for i in [-1, 0, 1]:
				var r: float = i * 0.35
				var tip := Vector2(sin(r), -cos(r)) * 12.0
				var side := Vector2(cos(r), sin(r)) * 1.5
				L.draw_colored_polygon(PackedVector2Array([-side, tip, side]), s1)
		"pole":
			L.draw_line(Vector2(0, 30), Vector2(0, -110), _a(Color("#b8a35a")), 3.0, true)
			for j in range(4):
				L.draw_line(Vector2(-2, -j * 32.0), Vector2(2, -j * 32.0), _a(Color("#7a6a3a")), 2.0)
		"bow":
			var pts := PackedVector2Array()
			for i in range(17):
				var a := lerpf(-1.2, 1.2, i / 16.0)
				pts.append(Vector2(sin(a) * 28.0, -cos(a) * 28.0 + 22.0).rotated(-PI / 2.0 + 0.2))
			L.draw_polyline(pts, _a(Color("#5a3e22")), 3.0, true)
			L.draw_polyline(PackedVector2Array([pts[0], Vector2(0, 0), pts[16]]), _a(Color(0.9, 0.86, 0.78, 0.7)), 0.8, true)

func _draw_world(L: Node2D) -> void:
	if encounter == "heifeng":
		_draw_flag(L)
	var order := units.duplicate()
	order.sort_custom(_draw_order)
	for u in order:
		_draw_ring(L, u)
	for u in order:
		_draw_fighter(L, u)

func _draw_order(a, b) -> bool:
	if a.alive != b.alive:
		return not a.alive
	return a.py < b.py

func _draw_ring(L: Node2D, u: Fighter) -> void:
	if not u.alive:
		return
	var s := scale_of(u)
	var col = null
	var w := 2.0
	if current == u:
		col = Color(0.91, 0.75, 0.42, 0.7 + sin(gt * 5.0) * 0.3)
	if targeting != null and targeting.valid.has(u):
		col = Color(1, 0.35, 0.27, 0.5 + sin(gt * 6.0) * 0.3) if u.side == "enemy" else Color(0.47, 0.86, 0.59, 0.5 + sin(gt * 6.0) * 0.3)
		if hover == u:
			w = 4.0
	if col == null:
		return
	var pts := _ellipse(Vector2(u.px, u.py), 40.0 * s, 12.0 * s, 32)
	pts.append(pts[0])
	L.draw_polyline(pts, col, w, true)

# ---------- 頭頂資訊 ----------
func intent_info(e: Fighter) -> Dictionary:
	if not e.alive:
		return {}
	if e.minion:
		return {"icon": "…", "text": "", "col": Color("#8a8070")}
	if e.intent_hidden and not e.revealed:
		return {"icon": "？", "text": "虛實難測", "col": Color("#b39ddb")}
	var it: Dictionary = e.intent
	if it.is_empty():
		return {}
	var tn: String = it.target.name if it.get("target") != null else ""
	if TUT_MOVES.has(it.type):
		var m: Dictionary = TUT_MOVES[it.type]
		var txt: String = m.name + ((" → " + tn) if tn != "" and m.has("pow") else "")
		return {"icon": m.icon, "text": txt, "col": m.col, "danger": m.get("danger", false)}
	match it.type:
		"strike": return {"icon": "劈", "text": "劈砍 → " + tn, "col": Color("#e8dcc4")}
		"charge": return {"icon": "蓄", "text": "準備蓄力", "col": Color("#ff9a6a")}
		"release": return {"icon": "危", "text": ("橫掃 → 前排全體" if encounter == "iron" else "蓄力重劈 → 前排全體"), "col": Color("#ff5a4a"), "danger": true}
		"stance": return {"icon": "架", "text": "架招反擊", "col": Color("#7fd3a0")}
		"dive": return {"icon": "突", "text": "切後排 → " + tn, "col": Color("#ffcf5a"), "danger": true}
		"reel": return {"icon": "晃", "text": "踉蹌", "col": Color("#a89b85")}
		"combo": return {"icon": "連", "text": "連斬三刀 → " + tn, "col": Color("#e8dcc4")}
		"knife": return {"icon": "鏢", "text": "飛刀 → " + tn, "col": Color("#ffcf5a"), "danger": true}
		"aim": return {"icon": "盯", "text": "盯上 " + tn, "col": Color("#ff9a6a")}
		"ultimate": return {"icon": "斷", "text": "斷橋一刀 → " + tn, "col": Color("#ff5a4a"), "danger": true}
	return {}

## 寨主下一手會打到這個隊友時，回傳那一招的描述（給頭頂的招架預告用）
func incoming_attack(u: Fighter) -> Dictionary:
	var b = get_unit("boss")
	if b == null or not b.alive or b.intent.is_empty():
		return {}
	if b.intent_hidden and not b.revealed:
		return {}
	var it: Dictionary = b.intent
	if TUT_MOVES.has(it.type):
		var m: Dictionary = TUT_MOVES[it.type]
		if m.has("pow") and it.get("target") == u:
			return {"kind": m.kind, "heavy": m.get("heavy", false), "aoe": false, "hidden": false}
		return {}
	match it.type:
		"strike":
			if it.get("target") == u:
				return {"kind": "melee", "heavy": false, "aoe": false, "hidden": false}
		"dive":
			if it.get("target") == u and u.row == "back":
				return {"kind": "melee", "heavy": false, "aoe": false, "hidden": false}
		"release":
			if u.row == "front":
				return {"kind": "melee", "heavy": true, "aoe": true, "hidden": false}
		"combo":
			if it.get("target") == u:
				return {"kind": "melee", "heavy": false, "aoe": false, "hidden": false}
		"knife":
			if it.get("target") == u:
				return {"kind": "ranged", "heavy": false, "aoe": false, "hidden": false}
		"ultimate":
			if it.get("target") == u:
				return {"kind": "melee", "heavy": true, "aoe": false, "hidden": false}
	return {}

func _draw_overhead(L: Node2D, u: Fighter) -> void:
	if not u.alive:
		return
	var s := scale_of(u)
	var top_y := u.py - fig_top(u) - (6.0 if u.look.has("art") else 0.0)
	if u.side == "enemy":
		var info := intent_info(u)
		if not info.is_empty():
			var bob := sin(gt * 3.0 + u.phase) * 2.0
			var tw := 0.0
			if info.text != "":
				tw = font.get_string_size(info.text, HORIZONTAL_ALIGNMENT_LEFT, -1, 13).x + 16.0
			var w := 28.0 + tw
			var r := Rect2(u.px - w / 2.0, top_y - 34.0 + bob, w, 26)
			bubble_style.border_color = Color(1, 0.35, 0.27, 0.6 + sin(gt * 8.0) * 0.4) if info.get("danger", false) else Color(0.78, 0.67, 0.47, 0.35)
			bubble_style.set_border_width_all(2 if info.get("danger", false) else 1)
			bubble_style.draw(L.get_canvas_item(), r)
			L.draw_circle(r.position + Vector2(13, 13), 10, info.col)
			_text(L, r.position + Vector2(13, 13), info.icon, 13, Color("#16110e"))
			if info.text != "":
				_text(L, r.position + Vector2(28, 13), info.text, 13, info.col, HORIZONTAL_ALIGNMENT_LEFT)
		if u.stance:
			L.draw_arc(Vector2(u.px - 30.0 * s, u.py - fig_top(u) * 0.45), 34.0 * s, -1.2, 1.2, 16, Color(0.5, 0.83, 0.63, 0.5 + sin(gt * 6.0) * 0.25), 2.0, true)
	else:
		# 招架預告：寨主下一手打到誰，就在誰頭上標出接不接得住
		var atk := incoming_attack(u)
		if not atk.is_empty():
			var pv := parry_preview(u, atk)
			var ok := pv.begins_with("可")
			_text(L, Vector2(u.px, top_y - 18), pv, 13, Color("#9fd8b0") if ok else Color("#ff8a7a"), HORIZONTAL_ALIGNMENT_CENTER, 4)
	var bw := (120.0 if u.elite else 76.0) if u.side == "enemy" else 70.0
	var bx := u.px - bw / 2.0
	var by := u.py + 12.0
	L.draw_rect(Rect2(bx - 1, by - 1, bw + 2, 7), Color(0, 0, 0, 0.6))
	L.draw_rect(Rect2(bx, by, bw * maxf(0.0, float(u.hp) / u.maxhp), 5), Color("#c4453d") if u.side == "enemy" else Color("#6fbf73"))
	if u.side == "enemy":
		L.draw_rect(Rect2(bx - 1, by + 7, bw + 2, 5), Color(0, 0, 0, 0.6))
		var full := u.broken > 0
		var sc := Color(1, 0.35, 0.27, 0.7 + sin(gt * 10.0) * 0.3) if full else Color("#d9a441")
		L.draw_rect(Rect2(bx, by + 8, bw * (1.0 if full else minf(1.0, u.stagger / u.stagger_max)), 3), sc)
		var nm := u.name
		if u.weak_known and u.weak != "":
			nm += "  弱：" + EL[u.weak].n
		_text(L, Vector2(u.px, by + 24), nm, 12, Color(0.94, 0.9, 0.82, 0.9), HORIZONTAL_ALIGNMENT_CENTER, 3)
		if full:
			var pulse := 1.0 + sin(gt * 8.0) * 0.06
			var c := Vector2(u.px + bw / 2.0 + 18.0, by + 4.0)
			L.draw_circle(c, 13.0 * pulse, Color("#b5382e"))
			_text(L, c, "破", 14, Color.WHITE)
			_text(L, Vector2(u.px + bw / 2.0 + 34.0, by + 5.0), "×%.1f" % (1.3 + 0.2 * u.break_stacks), 12, Color("#ff8a70"), HORIZONTAL_ALIGNMENT_LEFT, 3)
	else:
		var tags := u.name
		if u.shield > 0: tags += " ·護體%d" % u.shield
		_text(L, Vector2(u.px, by + 18), tags, 12, Color(0.94, 0.9, 0.82, 0.9), HORIZONTAL_ALIGNMENT_CENTER, 3)
		if u.shield > 0:
			L.draw_arc(Vector2(u.px, u.py - fig_top(u) * 0.45), fig_top(u) * 0.42, 0, TAU, 32, Color(1, 0.75, 0.4, 0.35 + sin(gt * 4.0) * 0.1), 2.0, true)

# ---------- 特效 ----------
func fx_slash(pos: Vector2, col: Color, dir: float, big := 1.0) -> void:
	fx.append({"k": "slash", "pos": pos, "col": col, "dir": dir, "big": big, "t0": gt, "life": 0.32})

func fx_burst(pos: Vector2, col: Color, n := 16, spd := 240.0) -> void:
	for i in range(n):
		var a := randf() * TAU
		var v := spd * (0.3 + randf())
		fx.append({"k": "p", "pos": pos, "vel": Vector2(cos(a) * v, sin(a) * v - 60.0), "col": col, "t0": gt, "life": 0.4 + randf() * 0.4, "r": 1.5 + randf() * 2.5})

func fx_ring(pos: Vector2, col: Color, r := 90.0, life := 0.5) -> void:
	fx.append({"k": "ring", "pos": pos, "col": col, "r": r, "t0": gt, "life": life})

func fx_text(pos: Vector2, text: String, col: Color, size_px := 22, life := 1.0) -> void:
	fx.append({"k": "txt", "pos": pos, "text": text, "col": col, "size": size_px, "t0": gt, "life": life})

func fx_banner(text: String, col: Color, sub := "") -> void:
	fx = fx.filter(func(f): return f.k != "banner")
	fx.append({"k": "banner", "text": text, "col": col, "sub": sub, "t0": gt, "life": 1.3})

func fx_taiji(pos: Vector2) -> void:
	fx.append({"k": "taiji", "pos": pos, "t0": gt, "life": 1.1})

func fx_proj(a: Vector2, b: Vector2, col: Color, dur := 0.22) -> void:
	fx.append({"k": "proj", "a": a, "b": b, "col": col, "t0": gt, "life": dur})

func fx_gather(pos: Vector2, col: Color, n: int) -> void:
	for i in range(n + 1):
		fx.append({"k": "gather", "pos": pos, "col": col, "r": 120.0 + i * 30.0, "t0": gt + i * 0.06, "life": 0.5})

func fx_wave(a: Vector2, b: Vector2, col: Color) -> void:
	fx.append({"k": "wave", "a": a, "b": b, "col": col, "t0": gt, "life": 0.45})

func fx_pillar(pos: Vector2, col: Color) -> void:
	fx.append({"k": "pillar", "pos": pos, "col": col, "t0": gt, "life": 0.8})
	fx_ring(pos, col, 160, 0.7)

func fx_flash(col: Color, life := 0.4) -> void:
	fx.append({"k": "flash", "col": col, "t0": gt, "life": life})

func fx_snow(n: int) -> void:
	for i in range(n):
		fx.append({"k": "flake", "pos": Vector2(randf_range(560, W), randf_range(-40, 300)), "vy": randf_range(70, 140), "sw": randf() * TAU,
			"t0": gt + randf() * 0.5, "life": 1.4 + randf() * 0.8, "r": 1.5 + randf() * 2.0})

func _draw_fx_add(L: Node2D) -> void:
	for f in fx:
		var k: float = (gt - f.t0) / f.life
		if k >= 1.0 or k < 0.0:
			continue
		match f.k:
			"gather":
				var gr: float = f.r * (1.0 - _ease(k))
				var gp := _ellipse(f.pos, gr, gr * 0.6, 32)
				gp.append(gp[0])
				L.draw_polyline(gp, Color(f.col, k), 2.0 + k * 4.0, true)
			"wave":
				var wp: Vector2 = (f.a as Vector2).lerp(f.b, _ease(k))
				var dir: float = signf((f.b as Vector2).x - (f.a as Vector2).x + 0.01)
				L.draw_set_transform(wp, 0.0, Vector2(dir, 1.0))
				for j in range(3):
					L.draw_arc(Vector2(-j * 18.0, 0), 46.0 - j * 6.0, -1.2, 1.2, 20, Color(f.col if j > 0 else Color.WHITE, (1.0 - k) * (0.9 - j * 0.25)), 10.0 - j * 3.0, true)
				L.draw_set_transform_matrix(Transform2D.IDENTITY)
			"pillar":
				var pw := 90.0 * (1.0 - k * 0.6)
				var pa := (k / 0.15) if k < 0.15 else (1.0 - k)
				for j in range(4):
					var ww := pw * (1.0 - j * 0.22)
					L.draw_rect(Rect2(f.pos.x - ww / 2.0, 0, ww, f.pos.y), Color(Color.WHITE if j == 3 else f.col, pa * (0.18 + j * 0.12)))
			"flash":
				L.draw_rect(Rect2(0, 0, W, H), Color(f.col, (1.0 - k) * 0.45))
			"flake":
				var tt: float = gt - f.t0
				var fp: Vector2 = f.pos + Vector2(sin(f.sw + tt * 2.0) * 18.0, f.vy * tt)
				var fa := minf(1.0, k * 4.0) * (1.0 - k)
				L.draw_circle(fp, f.r, Color(0.9, 0.96, 1.0, fa))
			"slash":
				L.draw_set_transform(f.pos, 0.0, Vector2(f.dir * f.big, f.big))
				var a0 := -2.2 + k * 0.4
				var a1 := a0 + 0.3 + _ease(minf(1.0, k * 2.5)) * 2.6
				for j in range(3):
					var c: Color = Color(1, 1, 1, 1.0 - k) if j == 0 else Color(f.col, (1.0 - k) * (0.6 - j * 0.2))
					var w := (3.0 if j == 0 else 10.0 + j * 8.0) * (1.0 - k * 0.6)
					L.draw_arc(Vector2.ZERO, 48.0 + j * 3.0, a0, a1, 24, c, w, true)
				L.draw_set_transform_matrix(Transform2D.IDENTITY)
			"p":
				var t: float = gt - f.t0
				var pos: Vector2 = f.pos + f.vel * t + Vector2(0, 300.0 * t * t)
				L.draw_circle(pos, f.r * (1.0 - k * 0.5), Color(f.col, 1.0 - k))
			"ring":
				var pts := _ellipse(f.pos, f.r * _ease(k), f.r * _ease(k) * 0.55, 36)
				pts.append(pts[0])
				L.draw_polyline(pts, Color(f.col, 1.0 - k), maxf(0.5, 6.0 * (1.0 - k)), true)
			"taiji":
				var r := 30.0 + _ease(k) * 50.0
				L.draw_set_transform(f.pos, k * 6.0, Vector2.ONE)
				var al := 1.0 - k
				var yang := Color(1, 0.55, 0.24, 0.8 * al)
				var yin := Color(0.43, 0.7, 1, 0.8 * al)
				L.draw_colored_polygon(_arc_poly(Vector2.ZERO, r, -PI / 2.0, PI / 2.0, 20), yang)
				L.draw_colored_polygon(_arc_poly(Vector2.ZERO, r, PI / 2.0, PI * 1.5, 20), yin)
				L.draw_circle(Vector2(0, -r / 2.0), r / 2.0, yang)
				L.draw_circle(Vector2(0, r / 2.0), r / 2.0, yin)
				L.draw_set_transform_matrix(Transform2D.IDENTITY)
			"proj":
				var e := _ease(k)
				var a: Vector2 = f.a
				var b: Vector2 = f.b
				var head := a.lerp(b, e) - Vector2(0, sin(k * PI) * 30.0)
				var kt := maxf(0.0, k - 0.15)
				var tailp := a.lerp(b, maxf(0.0, e - 0.15)) - Vector2(0, sin(kt * PI) * 30.0)
				L.draw_line(tailp, head, Color(f.col, 0.9), 3.0, true)
				L.draw_circle(head, 2.5, Color.WHITE)
	for u in units:
		var art := art_of(u)
		if not art.is_empty():
			var ft := fig_top(u)
			if u.flash > 0.0:
				L.draw_set_transform_matrix(_sprite_xf(u, _pose(u)))
				L.draw_texture_rect(art.tex, _sprite_rect(u, art), false, Color(u.flash * 0.9, u.flash * 0.85, u.flash * 0.75, 1.0))
				L.draw_set_transform_matrix(Transform2D.IDENTITY)
			if u.charging and u.alive:
				_glow(L, Vector2(u.px, u.py - ft * 0.5), ft * 0.42, Color(0.63, 0.16, 0.12, 0.22 + sin(gt * 20.0) * 0.1), 6)
			continue
		if u.flash > 0.0:
			var s := scale_of(u)
			L.draw_colored_polygon(_ellipse(Vector2(u.px, u.py - 48.0 * s), 26.0 * s, 48.0 * s, 20), Color(1, 1, 1, u.flash * 0.45))
		if u.charging and u.alive:
			var s2 := scale_of(u)
			_glow(L, Vector2(u.px, u.py - 60.0 * s2), 60.0 * s2, Color(0.63, 0.16, 0.12, 0.5 + sin(gt * 20.0) * 0.2), 6)

func _draw_over(L: Node2D) -> void:
	var order := units.duplicate()
	order.sort_custom(func(a, b): return a.py < b.py)
	for u in order:
		_draw_overhead(L, u)
	for f in fx:
		var k: float = (gt - f.t0) / f.life
		if k >= 1.0 or k < 0.0:
			continue
		if f.k == "txt":
			var pos: Vector2 = f.pos - Vector2(0, _ease(minf(1.0, k * 1.5)) * 46.0)
			var sc := 1.6 - k * 5.0 if k < 0.12 else 1.0
			var al := (1.0 - k) / 0.3 if k > 0.7 else 1.0
			L.draw_set_transform(pos, 0.0, Vector2(sc, sc))
			_text(L, Vector2.ZERO, f.text, f.size, Color(f.col, al), HORIZONTAL_ALIGNMENT_CENTER, 5)
			L.draw_set_transform_matrix(Transform2D.IDENTITY)
		elif f.k == "say":
			var al2 := (1.0 - k) / 0.15 if k > 0.85 else 1.0
			var tw := font.get_string_size(f.text, HORIZONTAL_ALIGNMENT_LEFT, -1, 17).x
			var r := Rect2(f.pos.x - tw / 2.0 - 12, f.pos.y - 30, tw + 24, 34)
			r.position.x = clampf(r.position.x, 8, W - r.size.x - 8)
			bubble_style.bg_color = Color(0.98, 0.95, 0.88, 0.94 * al2)
			bubble_style.draw(L.get_canvas_item(), r)
			bubble_style.bg_color = Color(0.063, 0.051, 0.043, 0.86)
			L.draw_colored_polygon(PackedVector2Array([Vector2(f.pos.x - 6, r.end.y - 1), Vector2(f.pos.x + 6, r.end.y - 1), Vector2(f.pos.x, r.end.y + 9)]), Color(0.98, 0.95, 0.88, 0.94 * al2))
			_text(L, Vector2(r.get_center().x, r.get_center().y), f.text, 17, Color(0.15, 0.1, 0.07, al2))
		elif f.k == "banner":
			var a := k / 0.15 if k < 0.15 else ((1.0 - k) / 0.25 if k > 0.75 else 1.0)
			var y := 168.0
			_vgrad(L, Rect2(0, y - 46, W, 46), Color(0, 0, 0, 0), Color(0, 0, 0, 0.65 * a))
			_vgrad(L, Rect2(0, y, W, 46), Color(0, 0, 0, 0.65 * a), Color(0, 0, 0, 0))
			var x := W / 2.0 + (1.0 - _ease(minf(1.0, k * 4.0))) * 80.0
			_ttext(L, Vector2(x, y - 6), f.text, 46, Color(f.col, a), 8)
			if f.sub != "":
				_text(L, Vector2(x, y + 26), f.sub, 16, Color(0.91, 0.86, 0.77, a), HORIZONTAL_ALIGNMENT_CENTER, 4)

# ---------- 隊伍面板 ----------
func _draw_party() -> void:
	var L := party_panel
	var i := 0
	L.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	for u in units:
		if u.side != "ally":
			continue
		var x := i * 204.0
		var y := 0.0 if current == u else 6.0
		var r := Rect2(x, y, 196, 150)
		card_style.border_color = Color("#e8c06a") if current == u else Color(0.75, 0.63, 0.43, 0.22)
		card_style.draw(L.get_canvas_item(), r)
		var art := art_of(u)
		if not art.is_empty():
			# 卡片右側淡淡露出半身立繪，往左漸隱進底色
			var bw := 92.0
			var sh: float = art.h * 0.5
			var sw: float = sh * bw / (r.size.y - 2.0)
			var src := Rect2(art.w * 0.5 - sw * 0.42, art.h * 0.02, sw, sh)
			var dst := Rect2(r.end.x - bw - 1, y + 1, bw, r.size.y - 2)
			L.draw_texture_rect_region(art.tex, dst, src, Color(1, 1, 1, (0.34 if u.alive else 0.14)))
			var bg: Color = card_style.bg_color
			_grad_poly(L, PackedVector2Array([dst.position, Vector2(dst.position.x + 56, dst.position.y), Vector2(dst.position.x + 56, dst.end.y), Vector2(dst.position.x, dst.end.y)]),
				bg, Color(bg, 0.0), dst.position, dst.position + Vector2(56, 0))
			_vgrad(L, Rect2(dst.position.x, dst.end.y - 50, bw, 50), Color(bg, 0.0), bg)
		var dim := 1.0 if u.alive else 0.4
		var ec: Color = EL[u.el].c
		var muted := Color(0.66, 0.6, 0.52, dim)
		_text(L, Vector2(x + 11, y + 16), u.name, 16, Color(0.94, 0.9, 0.83, dim), HORIZONTAL_ALIGNMENT_LEFT)
		var nw := font.get_string_size(u.name, HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x
		L.draw_rect(Rect2(x + 16 + nw, y + 7, 20, 18), Color(ec, 0.2 * dim))
		_text(L, Vector2(x + 26 + nw, y + 16), EL[u.el].n, 11, Color(ec, dim))
		var st := "前排" if u.row == "front" else "後排"
		if not u.alive: st = "倒下"
		_text(L, Vector2(x + 185 - font.get_string_size(st, HORIZONTAL_ALIGNMENT_LEFT, -1, 11).x, y + 16), st, 11, muted, HORIZONTAL_ALIGNMENT_LEFT)
		L.draw_rect(Rect2(x + 11, y + 30, 174, 8), Color(0.16, 0.09, 0.08, dim))
		_vgrad(L, Rect2(x + 11, y + 30, 174 * float(u.hp) / u.maxhp, 8), Color(0.88, 0.35, 0.28, dim), Color(0.64, 0.2, 0.16, dim))
		_text(L, Vector2(x + 11, y + 47), "氣血 %d/%d" % [u.hp, u.maxhp], 11, Color(0.72, 0.67, 0.58, dim), HORIZONTAL_ALIGNMENT_LEFT)
		_text(L, Vector2(x + 110, y + 47), ("內力 %d/%d" % [u.mp, u.maxmp]) if u.maxmp > 0 else "（無內力）", 11, Color(0.72, 0.67, 0.58, dim), HORIZONTAL_ALIGNMENT_LEFT)
		L.draw_rect(Rect2(x + 11, y + 57, 174, 5), Color(0.08, 0.13, 0.18, dim))
		L.draw_rect(Rect2(x + 11, y + 57, 174 * float(u.mp) / max(1, u.maxmp), 5), Color(0.33, 0.6, 0.83, dim))
		_text(L, Vector2(x + 11, y + 76), "氣勢", 11, muted, HORIZONTAL_ALIGNMENT_LEFT)
		for k in range(5):
			var px := x + 44.0 + k * 17.0
			var on: bool = k < u.mo
			L.draw_colored_polygon(PackedVector2Array([Vector2(px + 3, y + 72), Vector2(px + 16, y + 72), Vector2(px + 13, y + 80), Vector2(px, y + 80)]),
				Color(1, 0.82, 0.45, dim) if on else Color(0.23, 0.19, 0.14, dim))
		if u.mo < 1 and u.alive:
			_text(L, Vector2(x + 133, y + 76), "無法招架", 11, Color(1, 0.54, 0.48, dim), HORIZONTAL_ALIGNMENT_LEFT)
		var pnames: Array = parry_order(u).map(func(m): return PARRY[m].name)
		_text(L, Vector2(x + 11, y + 96), "招架：" + "・".join(pnames), 11, Color(0.62, 0.85, 0.69, dim), HORIZONTAL_ALIGNMENT_LEFT)
		var anames: Array = u.arts.map(func(a): return ART[a].name)
		_text(L, Vector2(x + 11, y + 114), "常駐：" + "・".join(anames), 11, muted, HORIZONTAL_ALIGNMENT_LEFT)
		if u.seized:
			_text(L, Vector2(x + 11, y + 134), "乘勢：搶到下一手", 12, Color("#ffc46a"), HORIZONTAL_ALIGNMENT_LEFT)
		elif u.next_mult > 1.0 or u.next_delay > 0.0:
			_text(L, Vector2(x + 11, y + 134), "灌勁：下一招 ×1.5" if u.next_mult > 1.0 else "凝寒：下一招延後目標", 12, Color("#ffd36a"), HORIZONTAL_ALIGNMENT_LEFT)
		i += 1

# ============================================================
# 戰鬥規則
# ============================================================
func _opp(a: String, b: String) -> bool:
	return (a == "yang" and b == "yin") or (a == "yin" and b == "yang")

func _clamp_mo(u: Fighter) -> void:
	u.mo = clampi(u.mo, 0, 5)

func _vary() -> float:
	return 0.92 + randf() * 0.16

func melee_targets() -> Array:
	var f: Array = enemies().filter(func(e): return e.row == "front")
	return f if not f.is_empty() else enemies()

func valid_targets(actor: Fighter, sk: Dictionary) -> Array:
	if sk.get("reach", "") == "ranged":
		return enemies()
	return melee_targets()

func pick_boss_intent(b: Fighter) -> void:
	if b == null or not b.alive:
		return
	if not setup.is_empty():
		_tut_intent(b)
		return
	var cyc: Array = IRON_CYCLE if encounter == "iron" else BOSS_CYCLE
	var type: String = cyc[boss_step % cyc.size()]
	boss_step += 1
	if randf() < 0.2:
		type = "combo" if encounter == "iron" else "strike"
	var target = null
	if type in ["combo", "knife", "aim"]:
		var al: Array = allies()
		if type == "combo":
			target = _pick(al.filter(func(a): return a.row == "front"))
		elif type == "knife":
			target = _pick(al.filter(func(a): return a.row == "back"))
		else:
			for a in al:
				if target == null or float(a.hp) / a.maxhp < float(target.hp) / target.maxhp:
					target = a
		if target == null:
			target = _pick(al)
	if type == "dive":
		var back: Array = allies().filter(func(a): return a.row == "back")
		if back.is_empty():
			type = "strike"
		else:
			target = _pick(back)
	if type == "strike":
		target = _pick(allies().filter(func(a): return a.row == "front"))
		if target == null:
			target = _pick(allies())
	b.intent = {"type": type, "target": target}
	var hide_chance := 0.75 if b.phase2 else (0.45 if encounter == "iron" else 0.55)
	b.intent_hidden = type in ["charge", "dive", "stance", "combo", "knife", "aim"] and randf() < hide_chance

func _tut_intent(b: Fighter) -> void:
	var cyc: Array = setup.cycle
	var type: String = cyc[boss_step % cyc.size()]
	boss_step += 1
	var m: Dictionary = TUT_MOVES[type]
	b.intent = {"type": type, "target": allies()[0] if m.has("pow") and not allies().is_empty() else null}
	b.intent_hidden = m.get("hidden", false)
	var shouts: Dictionary = setup.get("shout", {})
	if shouts.has(type) and not b.intent_hidden:
		var opts: Array = shouts[type]
		fx = fx.filter(func(f): return f.k != "say")
		fx.append({"k": "say", "pos": Vector2(b.px, b.py - fig_top(b) - 56.0), "text": opts[randi() % opts.size()], "t0": gt, "life": 2.2})
	if b.intent_hidden:
		coach("hidden")

## 教學戰敵人出手；回傳 true 表示意圖已由招式本身決定（蓄力），不重抽
func tut_act(b: Fighter, it: Dictionary, hidden: bool) -> bool:
	var m: Dictionary = TUT_MOVES[it.type]
	var t = allies()[0] if not allies().is_empty() else null
	if t == null:
		return false
	if m.has("move"):
		dist = int(m.move)
		if m.has("weapon") or it.type == "pole_grab":
			b.look["weapon"] = "pole"
		layout()
		add_log(m.line % b.name)
		fx_text(hit_pt(b) + Vector2(0, -80), m.name, m.col, 20)
		await wait(500)
		coach("far")
		return false
	if m.has("charge"):
		b.charging = true
		add_log(m.line % b.name)
		fx_ring(Vector2(b.px, b.py), Color(1, 0.24, 0.16), 90, 0.8)
		b.intent = {"type": m.charge, "target": t}
		b.intent_hidden = false
		await wait(700)
		return true
	var rng: int = int(m.get("range", 0))
	if setup.get("duel", false) and rng == 0 and dist > 0:
		dist = 0
		layout()
		add_log("%s衝了上來。" % b.name)
		await wait(300)
	if TUT_MOVES[it.type].has("exhaust"):
		b.charging = false
	if m.kind == "ranged":
		set_anim(b, "throw", 400)
		await wait(150)
		fx_proj(hit_pt(b), hit_pt(t), m.col, 0.22)
		await wait(200)
	else:
		set_anim(b, "lunge", 520 if m.get("heavy", false) else 440, {"tx": t.px + 58.0 * scale_of(t), "ty": t.py})
		await wait(220)
	add_log(m.line % [b.name, t.name] if m.line.count("%s") == 2 else m.line % b.name)
	var pw: float = m.pow
	if setup.get("duel", false) and rng >= 0 and dist != rng:
		pw *= 0.6
	var mo_before: int = t.mo
	var hit = hit_ally(b, t, pw, {"kind": m.kind, "heavy": m.get("heavy", false), "aoe": false, "hidden": hidden})
	if hidden:
		stats.hidden_hits += 1
		coach("hidden_hit")
	elif mo_before < 1 and hit == t:
		coach("no_mo_hit")
	if m.get("drain", 0) > 0 and t.alive and t.mo > 0:
		t.mo -= int(m.drain)
		_clamp_mo(t)
		fx_text(hit_pt(t) + Vector2(0, -90), "迷眼・氣勢 -1", Color("#c9a76a"), 18)
	await wait(420)
	if m.get("exhaust", false) and b.alive and b.broken <= 0:
		_break(b)
		fx_text(hit_pt(b) + Vector2(0, -110), "力竭・破綻", Color("#ff6a50"), 24, 1.4)
		add_log("%s撲完收不住，趴在地上爬不起來。" % b.name)
		coach("exhaust")
	if setup.has("spar_attacks"):
		spar_count += 1
	return false

func all_broken() -> bool:
	if setup.get("no_window", false):
		return false
	return not enemies().is_empty() and enemies().all(func(e): return e.broken > 0)

## 依投入的氣勢取招式型態；沒有特殊型態回傳空字典
func surge_form(sk: Dictionary, n: int) -> Dictionary:
	var best := {}
	for f in sk.get("surge", []):
		if n >= int(f.min):
			best = f
	return best

func pour_mult(n: int) -> float:
	return 1.0 + POUR_STEP * n

func _break(t: Fighter) -> void:
	t.broken = t.break_turns
	t.break_stacks = 0
	t.stagger = t.stagger_max
	stats.breaks += 1

func hit_enemy(a: Fighter, sk: Dictionary, t: Fighter, ch, scale := 1.0) -> Dictionary:
	var r := {"broke": false, "ko": false, "counter": false}
	var el: String = sk.get("el", "none")
	var heavy: bool = float(sk.get("pow", 1.0)) >= 1.6
	var mult := scale * a.next_mult
	var off_range: bool = setup.get("duel", false) and a.side == "ally" and dist != int(sk.get("range", 0))
	mult *= 1.0 + passive(a, el + "_pct")
	var stag := 12.0 + float(sk.get("stagger", 0.0))
	var parry := false
	var notes: Array = []
	var weak := false
	if t.minion:
		weak = true
	elif t.weak != "" and t.weak == el:
		weak = true
		if not t.weak_known:
			t.weak_known = true
			notes.append(["弱點揭露", Color("#ffd36a")])
			add_log("%s被%s打中要害，身形一滯，弱點露了出來。" % [t.name, {"yin": "陰柔勁", "yang": "陽剛勁", "none": "暗器"}[el]])
	if weak:
		mult *= 1.15 if t.minion else 1.5
		stag += 20.0 if t.minion else 30.0
		if not t.minion:
			a.mo += 1
			notes.append(["弱點", Color("#ffd36a")])
	if t.charging and sk.get("interrupt", false):
		t.charging = false
		stag += 45.0
		parry = true
		t.intent = {"type": "reel"}
		t.intent_hidden = false
		notes.append(["打斷！", Color("#ffb347")])
		stats.interrupts += 1
		coach("interrupt")
		add_log("%s截住了%s的刀勢，蓄力散了。" % [a.name, t.name])
	if t.stance:
		if sk.get("guard_break", false):
			t.stance = false
			parry = true
			stag += 40.0
			mult *= 1.2
			notes.append(["破防！", Color("#ffb347")])
			add_log("%s一劍從%s的刀縫裡穿了進去。" % [a.name, t.name])
		else:
			mult *= 0.3
			r.counter = true
			notes.append(["被架住", Color("#9fd8b0")])
	if off_range:
		mult *= 0.5
		notes.append(["身位不利", Color("#a89b85")])
	var def_mul := 1.0
	if t.broken > 0:
		mult *= 1.3 + 0.2 * t.break_stacks
		t.break_stacks += 1
		def_mul = 0.3
	if ch != null and ch.len > 0:
		mult *= 1.0 + 0.15 * ch.len
	var reso: bool = ch != null and ch.last != null and ch.last.tid == t.id and t.broken > 0 and _opp(ch.last.el, el)
	var dmg := maxi(1, roundi((a.atk * sk.pow * mult - t.def * def_mul) * _vary()))
	var extra := roundi(dmg * 0.5) if reso else 0
	if parry:
		a.mo += 1
		stats.parry += 1
	t.hp -= dmg + extra
	var delay: float = float(sk.get("delay", 0.0)) + a.next_delay
	if delay > 0.0 and t.hp > 0:
		t.ct -= delay
		notes.append(["延後", Color("#9ec9ff")])
	var hp := hit_pt(t)
	var col: Color = EL[el].c
	if sk.get("reach", "melee") == "melee":
		fx_slash(hp, col, 1.0 if a.side == "ally" else -1.0, 1.5 if heavy else 1.0)
	fx_burst(hp, col, 28 if heavy else 14)
	t.flash = 1.0
	set_anim(t, "hit", 320)
	fx_text(hp + Vector2(randf_range(-14, 14), -30), str(dmg), Color("#ffe08a") if heavy else Color.WHITE, 34 if heavy else 26)
	for i in range(notes.size()):
		fx_text(hp + Vector2(0, -70 - i * 24), notes[i][0], notes[i][1], 18, 1.2)
	shake = maxf(shake, 16.0 if heavy else 7.0)
	if reso:
		stats.reson += 1
		t.ct -= 40.0
		fx_taiji(hp)
		fx_text(hp + Vector2(0, -100), "陰陽震盪 +%d" % extra, Color("#ffd0ff"), 22, 1.4)
		fx_banner("陰陽震盪", Color("#f6d0ff"), "%s內息大亂，行動延後" % t.name)
		add_log("陰陽兩股勁力在%s體內一撞，他行動慢了半拍。" % t.name)
		hit_stop(140)
	if t.broken <= 0 and t.hp > 0:
		t.stagger += stag
		if t.stagger >= t.stagger_max:
			_break(t)
			t.ct -= 25.0
			if t.charging:
				t.charging = false
				t.intent = {"type": "reel"}
				t.intent_hidden = false
			t.stance = false
			r.broke = true
			fx_ring(Vector2(hp.x, t.py), Color(1, 0.35, 0.27), 120)
			fx_text(hp + Vector2(0, -120), "破綻！", Color("#ff6a50"), 30, 1.3)
			add_log("%s露出破綻。" % t.name)
			hit_stop(120)
			coach("broke")
	if heavy:
		hit_stop(90)
	if ch != null:
		ch.last = {"tid": t.id, "el": el}
	if t.hp <= 0:
		t.hp = 0
		r.ko = true
	return r

## 敵人打我方。atk = {kind: melee/ranged, heavy, aoe, hidden}
## 先判定護身（機率，依關係與性格），再由實際挨打的人判定招架（條件觸發）
func hit_ally(e: Fighter, t: Fighter, pw: float, atk: Dictionary) -> Fighter:
	var target := t
	var mult := 1.0
	var protector: Fighter = null
	if not atk.aoe:
		protector = roll_protect(t, atk)
		if protector != null:
			target = protector
			stats.protect += 1
	var method := pick_parry(target, atk)
	var hp := hit_pt(target)
	if protector != null:
		set_anim(protector, "lunge", 360, {"tx": t.px + (24.0 if protector.side == "ally" else -24.0), "ty": t.py + 4.0})
		fx_text(hp + Vector2(0, -96), "護身！", Color("#9fd8b0"), 22, 1.3)
		add_log(_protect_line(protector, t, method, atk))
	if method != "":
		target.mo -= 1
		_clamp_mo(target)
		stats.parry += 1
		match method:
			"hard":
				mult *= 0.6
			"soft":
				mult *= 0.5 if atk.heavy else 0.35
			"dodge":
				mult = 0.0
			"block":
				mult *= 0.4
		fx_text(hp + Vector2(0, -60), PARRY[method].name + "！", Color("#9fd8b0"), 22, 1.2)
		coach("parry")
		if protector == null:
			add_log("%s%s，接下%s這一招。" % [target.name, PARRY[method].name, e.name])
	mult *= 1.0 - passive(target, "dr")
	var dmg := 0
	if mult > 0.0:
		dmg = maxi(1, roundi((e.atk * pw * mult - target.def) * _vary()))
	if target.shield > 0 and dmg > 0:
		var ab := mini(target.shield, dmg)
		target.shield -= ab
		dmg -= ab
		fx_text(hp + Vector2(30, -20), "護體 -%d" % ab, Color("#ffcf8a"), 16)
	target.hp -= dmg
	stats.taken += dmg
	stats.raw += maxi(1, roundi(e.atk * pw - t.def))
	stats.enemy_attacks += 1
	# 招架成功＝拆招成功：依方式讓對方動搖或延後；打出破綻則乘勢搶先
	if method != "":
		var stag := 0.0
		match method:
			"hard": stag = 55.0 if atk.heavy else 35.0
			"soft":
				stag = 20.0
				e.ct -= 15.0 if atk.heavy else 30.0
				fx_text(hit_pt(e) + Vector2(0, -70), "延後", Color("#9ec9ff"), 16)
			"block": stag = 10.0
		if stag > 0.0 and e.broken <= 0 and e.alive:
			e.stagger += stag
			if e.stagger >= e.stagger_max:
				_break(e)
				stats.parry_break += 1
				fx_text(hit_pt(e) + Vector2(0, -110), "破綻！", Color("#ff6a50"), 28)
				add_log("%s招式被拆，露出破綻。" % e.name)
				if target.hp > 0 and not target.seized:
					target.seized = true
					target.ct = maxf(target.ct, 100.5)
					fx_text(hp + Vector2(0, -120), "乘勢・搶先", Color("#ffc46a"), 22, 1.3)
					add_log("%s拆招得手，乘勢搶到下一手。" % target.name)
	if method == "dodge":
		set_anim(target, "dodge", 380)
		fx_text(hp + Vector2(0, -30), "落空", Color("#cfe6ff"), 22)
	else:
		fx_slash(hp, Color(1, 0.31, 0.24), -1.0, 1.5 if atk.heavy else 1.0)
		fx_burst(hp, Color(1, 0.35, 0.27), 26 if atk.heavy else 12)
		target.flash = 1.0 if method == "" else 0.5
		set_anim(target, "hit" if method == "" else "parry", 320)
		fx_text(hp + Vector2(0, -30), str(dmg), Color("#ff8a7a"), 32 if atk.heavy else 24)
		shake = maxf(shake, (18.0 if atk.heavy else 6.0) * (1.0 if method == "" else 0.5))
	if target.hp <= 0:
		target.hp = 0
		target.alive = false
		set_anim(target, "down", 600)
		add_log("%s倒下了。" % target.name)
	return target

## 護身：每個能趕到的隊友依關係、性格、情勢擲一次，最多一人出手
func roll_protect(t: Fighter, atk: Dictionary):
	var cands: Array = []
	for pr in allies():
		if pr == t or not can_reach_protect(pr, t):
			continue
		cands.append({"u": pr, "p": protect_chance(pr, t, atk)})
	cands.sort_custom(func(a, b): return a.p > b.p)
	for c in cands:
		if randf() < c.p:
			return c.u
	return null

func _protect_line(pr: Fighter, t: Fighter, method: String, atk: Dictionary) -> String:
	var arrow: bool = atk.kind == "ranged"
	match method:
		"dodge":
			return "%s一把拽開%s，%s擦著兩人衣角過去。" % [pr.name, t.name, "箭" if arrow else "刀鋒"]
		"hard":
			return "%s搶到%s身前，硬生生架住這一刀。" % [pr.name, t.name]
		"soft":
			return "%s橫身插進來，順著刀勢一帶，把力道卸到一旁。" % pr.name
		"block":
			return "%s擋在%s前頭，一鏢打偏了來箭。" % [pr.name, t.name]
	return "%s想也沒想就撲到%s身前，用身子擋下這一%s。" % [pr.name, t.name, "箭" if arrow else "刀"]

# ============================================================
# 回合流程
# ============================================================
func start_battle() -> void:
	battle_loop()

func battle_loop() -> void:
	render_all()
	await wait(400)
	if not setup.is_empty():
		fx_banner(setup.get("title", "過招"), Color("#f0d79a"), setup.get("subtitle", ""))
		await wait(1200)
		coach("start")
		await wait(600)
	elif encounter == "iron":
		fx_banner("斷橋", Color("#f0d79a"), "鐵面刀客橫刀攔路")
		await wait(1300)
	else:
		fx_banner("黑風坡", Color("#f0d79a"), "偷襲得手，我方先手")
		await wait(1300)
	while not over:
		var u := advance_timeline()
		current = u
		render_all()
		if u.side == "ally":
			await ally_turn(u)
		else:
			await enemy_turn(u)
		current = null
		if check_end():
			break
		await wait(200)

func check_end() -> bool:
	if over:
		return true
	if not setup.is_empty():
		var res := ""
		if allies().is_empty():
			res = "lose"
		elif enemies().is_empty():
			res = "win"
		elif setup.has("spar_attacks") and spar_count >= int(setup.spar_attacks):
			res = "draw"
		elif setup.has("max_turns") and stats.hero_actions >= int(setup.max_turns):
			res = "draw"
		if res != "":
			over = true
			_finish(res)
			return true
		return false
	if allies().is_empty():
		over = true
		show_end("敗", "你們被一個一個按倒在地，綁回了寨裡。\n正式遊戲裡戰敗會轉進劇情（重傷、被俘、被救或奇遇），不會逼玩家讀檔。")
		return true
	if enemies().is_empty():
		over = true
		show_end(("斷橋・勝" if encounter == "iron" else "黑風坡・勝"), ("鐵面刀客倒在橋頭，斷刀落進了河裡。" if encounter == "iron" else "盡數擊倒。"))
		return true
	return false

func _finish(res: String) -> void:
	result = res
	waiting_for = "end"
	_clear_menu(4)
	_set_menu_head("過招結束", "")
	var ends: Dictionary = setup.get("end", {})
	fx_banner(ends.get(res, {"win": "勝", "lose": "敗", "draw": "不分勝負"}[res]), Color("#f0d79a"))
	coach(res)
	await wait(2200)
	battle_finished.emit(res)

func ally_turn(u: Fighter) -> void:
	u.shield = 0
	var regen := int(passive(u, "mp_regen"))
	if regen > 0:
		u.mp = mini(u.maxmp, u.mp + regen)
	var ch := {"len": 1 if u.seized else 0, "last": null, "granted": []}
	if u.seized:
		u.seized = false
		fx_banner("乘勢", Color("#ffc46a"), "%s拆招得手，搶先出手" % u.name)
	chain = ch
	var actor := u
	while true:
		current = actor
		render_all()
		var c := await get_choice(actor, ch)
		if c.kind == "siege":
			stats.actions += 1
			await siege()
			break
		if c.kind == "yield":
			await yield_scene()
			chain = null
			return
		stats.actions += 1
		if actor.id == "hero":
			stats.hero_actions += 1
		var momentum := await execute(actor, c, ch)
		render_all()
		if over or enemies().is_empty() or allies().is_empty():
			break
		if not momentum or ch.len >= 5:
			break
		ch.len += 1
		stats.chain_max = maxi(stats.chain_max, ch.len)
		fx_banner("乘勢", Color("#ffc46a"), "氣勢增傷 +%d%%　選擇接招的人" % (ch.len * 15))
		coach("chain")
		add_log("乘勢！氣勢增傷 +%d%%。" % (ch.len * 15))
		render_all()
		var nx := await choose_chain(ch, actor)
		if nx.kind == "siege":
			await siege()
			break
		if nx.kind == "yield":
			await yield_scene()
			chain = null
			return
		if nx.kind == "end":
			break
		actor = nx.unit
	chain = null
	layout()

## 執行一個行動，回傳是否取得乘勢
func execute(actor: Fighter, c: Dictionary, ch: Dictionary) -> bool:
	match c.kind:
		"skill":
			var sk: Dictionary = SK[c.sk]
			var free := all_broken()
			actor.mp -= sk.get("mp", 0)
			if free:
				if sk.get("cost", 0) > 0:
					stats.free += 1
			else:
				actor.mo -= sk.get("cost", 0)
			_clamp_mo(actor)
			var pour_n := 0
			var form := {}
			if free and c.get("pour", false) and actor.mo > 0 and sk.has("pow"):
				pour_n = actor.mo
				actor.mo = 0
				stats.pour += 1
				form = surge_form(sk, pour_n)
				if not form.is_empty():
					stats.surge += 1
					sk = sk.duplicate()
					sk.merge(form.over, true)
					sk.name = form.name
				await pour_intro(actor, sk, pour_n, form)
			var heavy: bool = float(sk.get("pow", 0.0)) >= 1.6
			if pour_n == 0 and (sk.get("mp", 0) > 0 or sk.get("cost", 0) > 0):
				fx_text(hit_pt(actor) + Vector2(0, -80), sk.name, EL[sk.get("el", "none")].c, 20, 1.1)
			if sk.get("kind", "") == "reveal":
				set_anim(actor, "cast", 500)
				for e in units:
					if e.side == "enemy":
						e.revealed = true
						e.weak_known = true
				var b = get_unit("boss")
				if b != null:
					b.intent_hidden = false
				if encounter == "iron":
					add_log("%s瞇眼看了一陣：「他那張鐵面底下有舊傷，暗器招呼得到。」" % actor.name)
				else:
					add_log("%s盯了寨主幾眼：「他右手重、左腳虛，怕的是陰柔路子。」" % actor.name)
				fx_ring(hit_pt(actor), Color(0.78, 0.67, 1.0), 160, 0.8)
				await wait(650)
				return false
			var targets: Array = [c.target] if c.target != null else []
			if sk.get("aoe", false):
				for e in enemies():
					if not targets.has(e):
						targets.append(e)
			var main: Fighter = targets[0]
			var scale := pour_mult(pour_n)
			var splash: float = sk.get("splash", 1.0)
			var hits: int = sk.get("hits", 1)
			var momentum := false
			var counter_list: Array = []
			for h in range(hits):
				if sk.reach == "melee":
					var dir := 1.0 if actor.side == "ally" else -1.0
					var dur := 620.0 if heavy else (300.0 if hits > 1 else 500.0)
					set_anim(actor, "lunge", dur, {"tx": main.px - 62.0 * dir * scale_of(main), "ty": main.py + 2.0})
					await wait(dur * 0.44)
				else:
					set_anim(actor, "throw", 380)
					await wait(120)
					for t in targets:
						fx_proj(hit_pt(actor), hit_pt(t), EL[sk.el].c)
					await wait(200)
				if form.get("fx", "") == "wave" and h == 0:
					for t in targets:
						if t != main:
							fx_wave(hit_pt(main) + Vector2(0, 40), hit_pt(t) + Vector2(0, 40), EL[sk.el].c)
				elif form.get("fx", "") == "pillar" and h == 0:
					for t in targets:
						fx_pillar(Vector2(t.px, t.py), EL[sk.el].c)
					fx_flash(Color(1, 0.8, 0.5), 0.5)
					shake = maxf(shake, 26.0)
				elif form.get("fx", "") in ["snow", "blizzard"]:
					fx_slash(hit_pt(main) + Vector2(randf_range(-20, 20), randf_range(-30, 10)), Color("#dff0ff"), 1.0, 1.1)
				for t in targets:
					if t.hp <= 0:
						continue
					var r := hit_enemy(actor, sk, t, ch, scale * (1.0 if t == main else splash))
					if (r.broke or r.ko) and not ch.granted.has(t.id):
						ch.granted.append(t.id)
						momentum = true
					if r.counter and not counter_list.has(t):
						counter_list.append(t)
				render_all()
				await wait(260 if hits > 1 and h < hits - 1 else (560 if heavy else 420))
			var push: float = sk.get("quake", 0.0) + sk.get("freeze", 0.0)
			if push > 0.0:
				for e in enemies():
					if e.hp > 0:
						e.ct -= push
						fx_text(hit_pt(e) + Vector2(0, -60), "凍住" if sk.has("freeze") else "震退", Color("#cfe6ff") if sk.has("freeze") else Color("#ffcf8a"), 20, 1.2)
				if sk.has("freeze"):
					fx_flash(Color(0.75, 0.88, 1.0), 0.6)
				await wait(400)
			actor.next_mult = 1.0
			actor.next_delay = 0.0
			if pour_n == 0:
				actor.mo += sk.get("gain", 0)
			_clamp_mo(actor)
			render_all()
			for t in counter_list:
				if t.alive and t.hp > 0 and actor.alive:
					await counter_attack(t, actor)
			for t in targets:
				if t.hp <= 0 and t.alive:
					await knock_down(t)
			return momentum and actor.alive
		"focus":
			var art: Dictionary = ART[c.art]
			set_anim(actor, "cast", 600)
			fx_ring(Vector2(actor.px, actor.py), EL[actor.el].c, 80, 0.7)
			fx_text(hit_pt(actor) + Vector2(0, -80), "%s・%s" % [art.name, art.trigger], Color("#ffd36a"), 20, 1.2)
			match art.trigger:
				"灌勁":
					actor.mp = mini(actor.maxmp, actor.mp + 20)
					actor.next_mult = 1.5
					add_log("%s運起赤陽訣，刀身隱隱發燙。" % actor.name)
				"護體":
					actor.mp = mini(actor.maxmp, actor.mp + 10)
					actor.shield = 45
					add_log("%s運起鐵骨功，周身筋骨一緊。" % actor.name)
				"凝寒":
					actor.mp = mini(actor.maxmp, actor.mp + 20)
					actor.next_delay = 40.0
					add_log("%s運起寒潭心法，劍上凝了一層霜。" % actor.name)
				"靜心":
					actor.mp = mini(actor.maxmp, actor.mp + 45)
					add_log("%s默念清心訣，氣息沉了下去。" % actor.name)
				"調息":
					actor.mp = mini(actor.maxmp, actor.mp + 30)
					actor.mo += 1
					_clamp_mo(actor)
					add_log("%s退開半步，吐納調息。" % actor.name)
			await wait(650)
		"item":
			items -= 1
			var t: Fighter = c.target
			var heal := roundi(t.maxhp * 0.4)
			stats.healed += mini(heal, t.maxhp - t.hp)
			t.hp = mini(t.maxhp, t.hp + heal)
			t.mp = mini(t.maxmp, t.mp + 10)
			set_anim(actor, "cast", 400)
			fx_burst(hit_pt(t), Color(0.47, 0.9, 0.59), 18, 120)
			fx_text(hit_pt(t) + Vector2(0, -30), "+%d" % heal, Color("#8ff0a0"), 24)
			add_log("%s給%s服下一顆金創丸。" % [actor.name, t.name])
			await wait(600)
		"move":
			dist = clampi(dist + int(c.d), 0, 2)
			set_anim(actor, "dodge" if c.d > 0 else "lunge", 360, {"tx": actor.px + 40.0, "ty": actor.py})
			layout()
			add_log("%s%s。" % [actor.name, "退開一步" if c.d > 0 else "搶上一步"])
			if dist == 0:
				coach("close")
			await wait(450)
		"swap":
			var t: Fighter = c.target
			var r := actor.row
			actor.row = t.row
			t.row = r
			var sl := actor.slot
			actor.slot = t.slot
			t.slot = sl
			layout()
			add_log("%s與%s換了位置。" % [actor.name, t.name])
			await wait(500)
	return false

## 傾勢起手：聚氣、喊出招式型態
func pour_intro(actor: Fighter, sk: Dictionary, n: int, form: Dictionary) -> void:
	var col: Color = EL[sk.get("el", "none")].c
	set_anim(actor, "cast", 520)
	fx_gather(hit_pt(actor), col, n)
	fx_text(hit_pt(actor) + Vector2(0, -90), "傾勢 %d・傷害 ×%.1f" % [n, pour_mult(n)], Color("#ffd36a"), 22, 1.3)
	if form.is_empty():
		fx_banner(sk.name, col, "%s傾盡 %d 點氣勢" % [actor.name, n])
		add_log("%s把一身氣勢全壓進這一招%s。" % [actor.name, sk.name])
	else:
		fx_banner(form.name, col, form.desc)
		add_log(form.line % actor.name)
		if form.fx == "snow" or form.fx == "blizzard":
			fx_snow(70 if form.fx == "blizzard" else 30)
	await wait(560)

## 敵方架招反擊（我方出手被架住）；這一下同樣可以招架與護身
func counter_attack(e: Fighter, a: Fighter) -> void:
	add_log("%s架開來招，順勢回砍%s。" % [e.name, a.name])
	set_anim(e, "lunge", 420, {"tx": a.px + 60.0 * scale_of(a), "ty": a.py})
	await wait(200)
	hit_ally(e, a, 1.2, {"kind": "melee", "heavy": false, "aoe": false, "hidden": false})
	render_all()
	await wait(380)

func knock_down(t: Fighter) -> void:
	var fate := auto_fate
	if fate == "" or t.elite:
		fate = await ask_fate(t)
	t.alive = false
	t.fate = fate
	t.intent = {}
	t.broken = 0
	t.charging = false
	set_anim(t, "down", 700)
	if fate == "kill":
		stats.kills += 1
		add_log("%s，擊殺。" % t.name)
		fx_text(hit_pt(t) + Vector2(0, -40), "擊殺", Color("#ff5a4a"), 22)
	else:
		stats.spares += 1
		add_log("%s被打倒在地，留了一命。" % t.name)
		fx_text(hit_pt(t) + Vector2(0, -40), "擊敗", Color("#e8dcc4"), 22)
	render_all()
	await wait(400)
	if t.elite and encounter == "heifeng" and not enemies().is_empty():
		await wait(300)
		for e in enemies():
			e.alive = false
			set_anim(e, "down", 900)
		add_log("嘍囉們看寨主倒了，刀往地上一扔，跪成一排。")
		over = true
		await wait(700)
		show_end("黑風坡・勝", "寨主倒下，嘍囉們棄刀求饒。")
	layout()

func siege() -> void:
	fx_banner("全隊圍攻", Color("#ffc46a"), "三人齊上")
	add_log("三人同時搶上，刀、劍、鏢一齊招呼。")
	await wait(500)
	for a in allies():
		var sk := {"name": "圍攻", "el": a.el, "pow": 1.1, "reach": "melee"}
		for e in enemies():
			if e.hp > 0:
				hit_enemy(a, sk, e, null)
		set_anim(a, "throw", 300)
		await wait(260)
	await wait(400)
	for e in enemies():
		if over:
			break
		if e.hp <= 0:
			await knock_down(e)

# ---------- 敵方回合 ----------
func enemy_turn(e: Fighter) -> void:
	if e.broken > 0:
		e.broken -= 1
		if e.broken == 0:
			e.stagger = 0.0
			e.break_stacks = 0
			fx_text(hit_pt(e) + Vector2(0, -80), "回穩", Color("#cfc2a8"), 18)
			add_log("%s穩住了身形。" % e.name)
	e.stance = false
	render_all()
	await wait(250)
	if e.minion:
		await minion_act(e)
	else:
		if encounter == "iron" and not e.phase2 and e.hp < e.maxhp * 0.5:
			e.phase2 = true
			e.spd += 2.0
			fx_banner("鐵面裂了", Color("#ff8a6a"), "鐵面刀客出手變快，虛招變多")
			add_log("鐵面從額角裂開一道縫。他把斷刀換到左手，腳下快了起來。")
			await wait(1100)
		await boss_act(e)
	render_all()

func minion_act(e: Fighter) -> void:
	var t = null
	if e.ranged:
		t = _pick(allies().filter(func(a): return a.row == "back"))
	else:
		t = _pick(allies().filter(func(a): return a.row == "front"))
	if t == null:
		t = _pick(allies())
	if t == null:
		return
	if e.ranged:
		set_anim(e, "throw", 400)
		await wait(150)
		fx_proj(hit_pt(e), hit_pt(t), Color(0.9, 0.82, 0.67), 0.25)
		await wait(240)
	else:
		set_anim(e, "lunge", 460, {"tx": t.px + 58.0 * scale_of(t), "ty": t.py})
		await wait(210)
	add_log("%s%s%s。" % [e.name, "一箭射向" if e.ranged else "揮刀砍向", t.name])
	hit_ally(e, t, 1.0, {"kind": "ranged" if e.ranged else "melee", "heavy": false, "aoe": false, "hidden": false})
	await wait(420)

func boss_act(b: Fighter) -> void:
	var it: Dictionary = b.intent if not b.intent.is_empty() else {"type": "strike", "target": null}
	var hidden: bool = b.intent_hidden and not b.revealed
	b.intent_hidden = false
	if TUT_MOVES.has(it.type):
		var keep: bool = await tut_act(b, it, hidden)
		if not keep:
			pick_boss_intent(b)
		layout()
		return
	match it.type:
		"reel":
			add_log("%s踉蹌退了兩步，喘著粗氣。" % b.name)
			fx_text(hit_pt(b) + Vector2(0, -80), "踉蹌", Color("#a89b85"), 20)
			await wait(500)
		"strike":
			var t = it.get("target")
			if t == null or not t.alive:
				t = _pick(allies().filter(func(a): return a.row == "front"))
				if t == null:
					t = _pick(allies())
			set_anim(b, "lunge", 520, {"tx": t.px + 66.0 * scale_of(t), "ty": t.py})
			await wait(240)
			add_log("%s掄刀劈向%s。" % [b.name, t.name])
			hit_ally(b, t, 1.15, {"kind": "melee", "heavy": false, "aoe": false, "hidden": hidden})
			await wait(440)
		"charge":
			b.charging = true
			add_log("%s把刀拖在地上，一步一步蓄勁。下一刀要掃整排人。" % b.name)
			fx_banner("蓄力", Color("#ff8a6a"), "%s下次行動將重劈前排全體：打斷，或留著氣勢招架" % b.name)
			fx_ring(Vector2(b.px, b.py), Color(1, 0.24, 0.16), 110, 0.8)
			b.intent = {"type": "release"}
			await wait(900)
			render_all()
			return
		"release":
			b.charging = false
			var fr: Array = allies().filter(func(a): return a.row == "front")
			set_anim(b, "lunge", 700, {"tx": (fr[0].px if not fr.is_empty() else 500.0) + 80.0, "ty": 490.0})
			await wait(320)
			hit_stop(160)
			fx_banner("橫掃千軍" if encounter == "iron" else "鬼頭開山", Color("#ff6a50"))
			add_log("%s一刀橫掃前排。" % b.name)
			for t in fr:
				if t.alive:
					hit_ally(b, t, 2.3, {"kind": "melee", "heavy": true, "aoe": true, "hidden": false})
			await wait(600)
			if b.alive and b.broken <= 0:
				_break(b)
				fx_text(hit_pt(b) + Vector2(0, -110), "力竭・破綻", Color("#ff6a50"), 24, 1.4)
				add_log("%s收刀慢了一拍，門戶大開。" % b.name)
		"combo":
			var t = it.get("target")
			if t == null or not t.alive:
				t = _pick(allies().filter(func(a): return a.row == "front"))
				if t == null:
					t = _pick(allies())
			add_log("%s欺身而上，刀光一連三閃，全落在%s身上。" % [b.name, t.name])
			for i in range(3):
				if not t.alive:
					break
				set_anim(b, "lunge", 300, {"tx": t.px + 66.0 * scale_of(t), "ty": t.py})
				await wait(130)
				hit_ally(b, t, 0.55, {"kind": "melee", "heavy": false, "aoe": false, "hidden": hidden})
				render_all()
				await wait(220)
			await wait(200)
		"knife":
			var t = it.get("target")
			if t == null or not t.alive:
				t = _pick(allies())
			set_anim(b, "throw", 400)
			await wait(150)
			fx_proj(hit_pt(b), hit_pt(t), Color(0.85, 0.88, 0.92), 0.2)
			await wait(200)
			add_log("%s甩手一把飛刀，直取%s。" % [b.name, t.name])
			hit_ally(b, t, 1.3, {"kind": "ranged", "heavy": false, "aoe": false, "hidden": hidden})
			await wait(420)
		"aim":
			var t = it.get("target")
			if t == null or not t.alive:
				t = _pick(allies())
			b.charging = true
			add_log("%s盯住%s，刀尖慢慢垂到地上。這一刀要斷人生路。" % [b.name, t.name])
			fx_banner("斷橋一刀", Color("#ff8a6a"), "%s下次行動重砍%s：打斷它，或留著氣勢接" % [b.name, t.name])
			fx_ring(Vector2(t.px, t.py), Color(1, 0.24, 0.16), 80, 0.9)
			b.intent = {"type": "ultimate", "target": t}
			await wait(900)
			render_all()
			return
		"ultimate":
			b.charging = false
			var t = it.get("target")
			if t == null or not t.alive:
				t = _pick(allies())
			set_anim(b, "lunge", 700, {"tx": t.px + 70.0 * scale_of(t), "ty": t.py})
			await wait(320)
			hit_stop(180)
			fx_banner("斷橋一刀", Color("#ff6a50"))
			add_log("%s一刀劈下，地上裂開一道口子。" % b.name)
			hit_ally(b, t, 3.0, {"kind": "melee", "heavy": true, "aoe": false, "hidden": false})
			await wait(600)
			if b.alive and b.broken <= 0:
				_break(b)
				fx_text(hit_pt(b) + Vector2(0, -110), "力竭・破綻", Color("#ff6a50"), 24, 1.4)
				add_log("%s這一刀用老了，一時收不回來。" % b.name)
		"stance":
			b.stance = true
			set_anim(b, "cast", 400)
			add_log("%s橫刀當胸，等人送上門來。（尋常招式會被架住並遭反擊；用破防招式可拆）" % b.name)
			fx_text(hit_pt(b) + Vector2(0, -80), "架招反擊", Color("#7fd3a0"), 22, 1.3)
			await wait(600)
		"dive":
			var t = it.get("target")
			if t == null or not t.alive:
				add_log("%s撲了個空。" % b.name)
			elif t.row == "front":
				set_anim(b, "lunge", 520, {"tx": t.px + 66.0 * scale_of(t), "ty": t.py - 10.0})
				await wait(240)
				add_log("%s想繞到後頭，%s早已換到前排，一刀落空。" % [b.name, t.name])
				fx_text(hit_pt(t) + Vector2(0, -60), "拆招！撲空", Color("#9fd8b0"), 22, 1.2)
				stats.parry += 1
				t.mo += 1
				_clamp_mo(t)
				if b.broken <= 0:
					b.stagger += 35.0
					if b.stagger >= b.stagger_max:
						_break(b)
						add_log("%s收勢不住，露出破綻。" % b.name)
				await wait(400)
			else:
				set_anim(b, "lunge", 560, {"tx": t.px + 66.0 * scale_of(t), "ty": t.py})
				await wait(260)
				add_log("%s越過前排，直撲%s。" % [b.name, t.name])
				hit_ally(b, t, 1.8, {"kind": "melee", "heavy": false, "aoe": false, "hidden": hidden})
				await wait(440)
	pick_boss_intent(b)
	layout()

# ============================================================
# 玩家輸入
# ============================================================
## 測試與外部呼叫用：直接送出選擇
func submit(c: Dictionary) -> void:
	choice_made.emit(c)

func get_choice(actor: Fighter, ch: Dictionary) -> Dictionary:
	waiting_for = "action"
	pending_actor = actor
	pour_on = false
	if not setup.is_empty():
		var b = get_unit("boss")
		coach("menu")
		if b != null and b.alive:
			var inc := incoming_attack(actor)
			if b.charging:
				coach("charging")
			if not inc.is_empty() and actor.mo < 1:
				coach("no_mo")
			elif not inc.is_empty():
				coach("can_parry")
			if b.broken > 0:
				coach("broken")
		if dist == 2:
			coach("far_menu")
	_show_action_menu(actor, ch)
	var c: Dictionary = await choice_made
	waiting_for = ""
	pending_actor = null
	targeting = null
	menu_keys = []
	return c

func can_use(actor: Fighter, id: String) -> bool:
	var sk: Dictionary = SK[id]
	return (all_broken() or actor.mo >= sk.get("cost", 0)) and actor.mp >= sk.get("mp", 0) and (sk.get("kind", "") == "reveal" or not valid_targets(actor, sk).is_empty())

func _cost_text(sk: Dictionary) -> String:
	var parts: Array = []
	if sk.get("mp", 0) > 0: parts.append("內力 %d" % sk.mp)
	if sk.get("cost", 0) > 0: parts.append("氣勢 %d" % sk.cost)
	if parts.is_empty(): parts.append("無消耗")
	if sk.get("gain", 0) > 0: parts.append("氣勢 +1")
	return "・".join(parts)

func _show_action_menu(actor: Fighter, ch: Dictionary) -> void:
	targeting = null
	var in_chain: bool = ch.len > 0
	_clear_menu(4)
	var free := all_broken()
	var head_sub: String = ("氣勢增傷 +%d%%" % (ch.len * 15)) if in_chain else (("前排" if actor.row == "front" else "後排") + ("　金創丸 ×%d" % items if setup.is_empty() or items > 0 else ""))
	if free:
		head_sub = "全場破綻：出招不耗氣勢　" + head_sub
	_set_menu_head(actor.name + ("・乘勢接招" if in_chain else " 的行動"), head_sub)
	var pouring := free and pour_on and actor.mo > 0
	for id in actor.skills:
		var sk: Dictionary = SK[id]
		var desc: String = "【%s】" % sk.get("grade", "") + sk.desc
		var sub := _cost_text(sk)
		if free and sk.get("cost", 0) > 0:
			sub = sub.replace("氣勢 %d" % sk.cost, "氣勢免")
		if sk.has("surge"):
			var forms: Array = []
			for f in sk.surge:
				forms.append("傾勢 %d 點以上化為「%s」：%s" % [f.min, f.name.split("・")[1], f.desc])
			desc += "\n地品武學，" + "；".join(forms) + "。"
		if pouring and sk.has("pow"):
			var form := surge_form(sk, actor.mo)
			sub = ("→" + form.name.split("・")[1]) if not form.is_empty() else ("傾勢 ×%.1f" % pour_mult(actor.mo))
		elif not free and sk.get("cost", 0) > 0:
			desc += "　（花掉氣勢後，剩不到 1 點就無法招架）"
		_menu_button(sk.name, sub, sk.get("el", "none"), can_use(actor, id), _use_skill.bind(actor, id, ch), desc, pouring and sk.has("surge"))
	if free:
		_menu_button("傾勢：" + ("開" if pouring else "關"), "投入全部 %d 點氣勢" % actor.mo, "", actor.mo > 0, _toggle_pour.bind(actor, ch),
			"把身上的氣勢全部灌進下一招，每點傷害 +%d%%。地品以上的武學投入夠多，招式會變形。用完氣勢就無法招架。" % roundi(POUR_STEP * 100), pouring)
		if not in_chain:
			_menu_button("全隊圍攻", "三人齊上", "", true, func(): submit({"kind": "siege"}), "全場敵人都在破綻中：三人一齊出手，每人打每個敵人一下。", true)
	if setup.get("duel", false):
		_menu_button("上步", "身位：" + ["貼身", "中距", "遠距"][dist], "", dist > 0, func(): submit({"kind": "move", "d": -1}), "往前搶一步。拳要貼身才有全力。")
		_menu_button("退步", "", "", dist < 2, func(): submit({"kind": "move", "d": 1}), "往後退一步。")
	if not in_chain and setup.is_empty() or (not in_chain and not _triggerable_arts(actor).is_empty()):
		_menu_button("運功", "挑一部心法發動", "", not _triggerable_arts(actor).is_empty(), _show_focus_menu.bind(actor, ch), "從學過的心法挑一部，發動它的特殊效果。常駐效果不必運功，一直都在。")
	if not in_chain and (setup.is_empty() or items > 0):
		_menu_button("用藥", "金創丸 ×%d" % items, "", items > 0,
			func(): _pick_target(actor, allies(), func(t): submit({"kind": "item", "target": t}), "選擇服藥的人", "", _show_action_menu.bind(actor, ch)),
			"回復一名隊友四成氣血與少許內力。")
	if not in_chain and allies().size() > 1:
		var others: Array = allies().filter(func(a): return a.row != actor.row)
		_menu_button("換位", "前後排互換", "", not others.is_empty(),
			func(): _pick_target(actor, others, func(t): submit({"kind": "swap", "target": t}), "選擇換位的對象", "", _show_action_menu.bind(actor, ch)),
			"與另一排的隊友互換位置。被「切後排」盯上的人換到前排，對方就會撲空。")
	desc_label.text = "這是額外的一手：打出新的破綻或擊倒敵人，可以繼續乘勢。" if in_chain else "招架是自動的：看得見的招、身上留著氣勢、自己的武學接得住，就會接。"
	if free:
		desc_label.text = "全場破綻！出招不耗氣勢；開「傾勢」把氣勢全部灌進這一招。"
	if tut_hint != "":
		desc_label.text = "【教學】" + tut_hint

func _toggle_pour(actor: Fighter, ch: Dictionary) -> void:
	pour_on = not pour_on
	_show_action_menu(actor, ch)

func _triggerable_arts(actor: Fighter) -> Array:
	return actor.arts.filter(func(a): return ART[a].has("trigger"))

func _show_focus_menu(actor: Fighter, ch: Dictionary) -> void:
	_clear_menu(3)
	_set_menu_head("%s 運功：挑一部心法" % actor.name, "常駐效果照樣生效")
	for a in _triggerable_arts(actor):
		var art: Dictionary = ART[a]
		_menu_button("%s・%s" % [art.name, art.trigger], art.t_desc, "", true, func(): submit({"kind": "focus", "art": a}),
			"觸發：%s。常駐：%s。" % [art.t_desc, art.p_desc])
	_menu_button("返回", "", "", true, _show_action_menu.bind(actor, ch))
	var lines: Array = []
	for a in actor.arts:
		lines.append("%s（%s）%s" % [ART[a].name, ART[a].type, ART[a].p_desc])
	desc_label.text = "常駐：" + "；".join(lines)

func _use_skill(actor: Fighter, id: String, ch: Dictionary) -> void:
	var sk: Dictionary = SK[id]
	if sk.get("kind", "") == "reveal" or sk.get("aoe", false):
		submit({"kind": "skill", "sk": id, "target": null, "pour": pour_on})
		return
	_pick_target(actor, valid_targets(actor, sk), func(t): submit({"kind": "skill", "sk": id, "target": t, "pour": pour_on}), sk.name + "：選擇目標", id, _show_action_menu.bind(actor, ch))

func _pick_target(actor: Fighter, valid: Array, cb: Callable, title: String, sk_id: String, back: Callable) -> void:
	targeting = {"valid": valid, "cb": cb, "sk": sk_id, "actor": actor, "back": back}
	_clear_menu(3)
	_set_menu_head(title, "點畫面上的人物或下方按鈕；右鍵／Esc 返回")
	for t in valid:
		var sub := ""
		if sk_id != "":
			sub = "・".join(predict(actor, sk_id, t))
		else:
			sub = "氣血 %d/%d" % [t.hp, t.maxhp]
		_menu_button(t.name, sub if sub != "" else "一般命中", "", true, cb.bind(t))
	_menu_button("返回", "", "", true, back)

func predict(a: Fighter, sk_id: String, t: Fighter) -> Array:
	var sk: Dictionary = SK[sk_id]
	var out: Array = []
	if sk.get("kind", "") != "":
		return out
	if t.charging and sk.get("interrupt", false): out.append("打斷蓄力")
	if t.stance: out.append("破防" if sk.get("guard_break", false) else "會被架住並反擊")
	if t.weak_known and t.weak == sk.el: out.append("弱點")
	if t.minion: out.append("動搖大")
	if t.broken > 0:
		var m := 1.3 + 0.2 * t.break_stacks
		if sk.get("hits", 1) > 1:
			out.append("破綻 ×%.1f 起，每劍再疊" % m)
		else:
			out.append("破綻 ×%.1f" % m)
	if chain != null and chain.last != null and chain.last.tid == t.id and t.broken > 0 and _opp(chain.last.el, sk.el):
		out.append("陰陽震盪")
	if pour_on and pending_actor != null and pending_actor.mo > 0 and all_broken():
		out.append("傾勢 ×%.1f" % pour_mult(pending_actor.mo))
	return out

func choose_chain(ch: Dictionary, actor: Fighter) -> Dictionary:
	waiting_for = "chain"
	var all_broken: bool = not enemies().is_empty() and enemies().all(func(e): return e.broken > 0)
	_clear_menu(3)
	_set_menu_head("乘勢！由誰接招？", "氣勢增傷 +%d%%，交棒時一併傳下去" % (ch.len * 15))
	var last = ch.last
	var lt = get_unit(last.tid) if last != null else null
	for a in allies():
		var reso: bool = lt != null and lt.alive and lt.broken > 0 and _opp(last.el, a.el)
		var hint := "可觸發陰陽震盪" if reso else ("自己追擊" if a == actor else "接招")
		_menu_button("%s（%s）" % [a.name, EL[a.el].n], hint, a.el, true, func(): submit({"kind": "ally", "unit": a}), "", reso)
	if all_broken:
		_menu_button("全隊圍攻", "全場敵人都在破綻中", "", true, func(): submit({"kind": "siege"}), "", true)
		_menu_button("逼降", "停手談判", "", true, func(): submit({"kind": "yield"}), "", true)
	_menu_button("收手", "放棄這次乘勢", "", true, func(): submit({"kind": "end"}))
	desc_label.text = "打出破綻或擊倒敵人，就多一手。一陽一陰接連打中同一個破綻目標，會觸發陰陽震盪。"
	var c: Dictionary = await choice_made
	waiting_for = ""
	return c

func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		hover = unit_at(event.position)
		if targeting != null and targeting.sk != "" and hover != null and targeting.valid.has(hover):
			var pr := predict(targeting.actor, targeting.sk, hover)
			desc_label.text = "%s：%s" % [hover.name, "・".join(pr) if not pr.is_empty() else "一般命中"]
		mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND if targeting != null and hover != null and targeting.valid.has(hover) else Control.CURSOR_ARROW
	elif event is InputEventMouseButton and event.pressed:
		if event.button_index == MOUSE_BUTTON_LEFT and targeting != null:
			var u = unit_at(event.position)
			if u != null and targeting.valid.has(u):
				targeting.cb.call(u)
		elif event.button_index == MOUSE_BUTTON_RIGHT and targeting != null:
			targeting.back.call()

func _unhandled_input(event: InputEvent) -> void:
	if not (event is InputEventKey and event.pressed and not event.echo) or modal.visible:
		return
	if event.keycode == KEY_ESCAPE and targeting != null:
		targeting.back.call()
		return
	var n: int = event.keycode - KEY_1
	if n >= 0 and n < 9 and n < menu_keys.size() and menu_keys[n].is_valid():
		menu_keys[n].call()

func unit_at(pos: Vector2):
	var best = null
	var bd := INF
	for u in units:
		if not u.alive:
			continue
		var s := scale_of(u)
		if absf(pos.x - u.px) < (40.0 if u.look.has("art") else 32.0) * s and pos.y < u.py + 14.0 and pos.y > u.py - fig_top(u):
			var d := absf(pos.y - (u.py - 50.0 * s)) + absf(pos.x - u.px)
			if d < bd:
				bd = d
				best = u
	return best

# ============================================================
# 彈窗
# ============================================================
func _open_modal(title: String, body: String, note := "") -> VBoxContainer:
	for c in modal.get_children():
		modal.remove_child(c)
		c.queue_free()
	var dim := ColorRect.new()
	dim.color = Color(0.02, 0.016, 0.012, 0.62)
	dim.size = Vector2(W, H)
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	modal.add_child(dim)
	var cc := CenterContainer.new()
	cc.size = Vector2(W, H)
	modal.add_child(cc)
	var panel := PanelContainer.new()
	var ps := _style(Color("#211c17"), Color("#8a6d3e"), 10, 1)
	ps.content_margin_left = 28
	ps.content_margin_right = 28
	ps.content_margin_top = 22
	ps.content_margin_bottom = 22
	panel.add_theme_stylebox_override("panel", ps)
	cc.add_child(panel)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 8)
	v.custom_minimum_size = Vector2(560, 0)
	panel.add_child(v)
	var tl := _label(title, 26, Color("#f0d79a"))
	tl.add_theme_font_override("font", title_font)
	v.add_child(tl)
	var b := _label(body, 14, Color("#d8ccb4"))
	b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	b.custom_minimum_size = Vector2(560, 0)
	v.add_child(b)
	if note != "":
		var n := _label(note, 12, Color("#8e8270"))
		n.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		n.custom_minimum_size = Vector2(560, 0)
		v.add_child(n)
	modal.visible = true
	return v

func _modal_button(v: VBoxContainer, text: String, sub: String, cb: Callable) -> void:
	var b := Button.new()
	b.text = text + ("　" + sub if sub != "" else "")
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = Vector2(0, 38)
	b.add_theme_stylebox_override("normal", _style(Color("#2b2620"), Color("#4a3f31"), 6, 1))
	b.add_theme_stylebox_override("hover", _style(Color("#3a3228"), Color("#c9a35a"), 6, 1))
	b.add_theme_stylebox_override("pressed", _style(Color("#3a3228"), Color("#c9a35a"), 6, 1))
	b.pressed.connect(cb)
	v.add_child(b)

func close_modal() -> void:
	modal.visible = false

func ask_fate(t: Fighter) -> String:
	waiting_for = "fate"
	var v := _open_modal(t.name + "倒地", ("鐵面刀客半跪在地，鐵面下的呼吸又粗又急。" if encounter == "iron" else "寨主單膝跪地，刀撐著身子，還想站起來。") if t.elite else "%s抱著傷處在地上打滾。" % t.name, "擊殺會計入武學代價與性格偏移。")
	var cb: CheckBox = null
	if not t.elite:
		cb = CheckBox.new()
		cb.text = "之後的雜兵都這樣處理"
		cb.add_theme_font_size_override("font_size", 12)
		cb.focus_mode = Control.FOCUS_NONE
	_modal_button(v, "擊敗", "留他一命", func(): submit({"kind": "fate", "fate": "spare", "remember": cb != null and cb.button_pressed}))
	_modal_button(v, "擊殺", "", func(): submit({"kind": "fate", "fate": "kill", "remember": cb != null and cb.button_pressed}))
	if cb != null:
		v.add_child(cb)
	var c: Dictionary = await choice_made
	waiting_for = ""
	close_modal()
	if c.get("remember", false):
		auto_fate = c.fate
	return c.fate

const YIELD_IRON := [
	["beg", "逼其認輸", "{b}把刀插進土裡，鐵面下傳出一聲悶笑：「我認輸。」"],
	["money", "索要錢財", "{b}丟過來一張銀票：「我的命，值這個價。」（獲得：銀票三百兩）"],
	["intel", "逼問來歷", "「僱我的人沒露臉，」{b}喘著氣，「只知道銀子是從江上送來的。」"],
	["recruit", "招攬入夥", "{b}沉默很久：「跟你走可以。哪天有人出的價比你高，我就走。」"],
	["free", "放走", "你收刀讓路。{b}撿起斷刀，頭也不回地走下山去。"],
]
const YIELD_OPTS := [
	["beg", "逼其求饒", "{b}把刀往地上一插，雙膝落地。「黑風坡從今天起，不攔過路的。」"],
	["money", "索要錢財", "{b}解下腰間錢袋拋過來，又朝寨後努了努嘴：「地窖裡還有。」（獲得：碎銀一百二十兩）"],
	["intel", "逼問情報", "「上個月那批貨，不是我們劫的。」{b}喘著氣，「山下有人出價，叫我們守這條路三天。」"],
	["recruit", "招攬入夥", "{b}盯了你半晌：「要這幾十號人跟你，你得管他們的飯。」（可招攬：黑風寨眾）"],
	["free", "放走", "你讓開山道。{b}拖著傷，帶嘍囉退進林子，走幾步回一次頭。"],
]

func yield_scene() -> void:
	waiting_for = "yield"
	var boss = get_unit("boss")
	var v := _open_modal("逼降", "%s已露出破綻。你們收住手，刀尖還指著他。" % boss.name, "選項依主角性格開放，結果連到恩、仇與聲望（此 demo 全開）。")
	var opts: Array = YIELD_IRON if encounter == "iron" else YIELD_OPTS
	for o in opts:
		_modal_button(v, o[1], "", func(): submit({"kind": "yield_opt", "id": o[0]}))
	var c: Dictionary = await choice_made
	waiting_for = ""
	var text := ""
	for o in opts:
		if o[0] == c.id:
			text = String(o[2]).replace("{b}", boss.name)
	over = true
	for e in enemies():
		e.alive = false
		set_anim(e, "down", 900)
	close_modal()
	show_end("逼降成功", text)

func _stats_text() -> String:
	return "我方行動：%d（主角 %d）　招架成功：%d　招架打出破綻：%d　護身：%d\n打出破綻：%d　陰陽震盪：%d　最長乘勢：%d 連　擊敗／擊殺：%d／%d" % [
		stats.actions, stats.hero_actions, stats.parry, stats.parry_break, stats.protect, stats.breaks, stats.reson, stats.chain_max, stats.spares, stats.kills]

func show_end(title: String, text: String) -> void:
	waiting_for = "end"
	_clear_menu(4)
	_set_menu_head("戰鬥結束", "")
	fx_banner(title, Color("#f0d79a"))
	await wait(900)
	var v := _open_modal(title, text + "\n\n" + _stats_text(), "戰後：傷勢、擊殺紀錄計入武學代價與性格偏移（此 demo 不結算）。")
	_modal_button(v, "再打一場", "", _restart)

func _on_help() -> void:
	show_help(false)

func show_help(first: bool) -> void:
	var body := "核心循環：看破意圖 → 見招拆招 → 打出破綻 → 乘勢爆發\n\n" + \
		"・招式不分級：學到的都能用，只看內力與氣勢夠不夠。\n" + \
		"・運功：學過的內功、輕功都有常駐效果，會疊加；運功時從心法裡挑一部發動特殊效果。\n" + \
		"・招架是自動的，三個條件都要成立：看得見（不是「？」虛招）、身上留著至少 1 點氣勢（招架會用掉）、自己的武學接得住。\n" + \
		"　硬接：兵器拳腳、含重擊，對方動搖大增。卸力：兵器拳腳，重擊只卸一半，對方行動延後。\n" + \
		"　閃身：單體攻擊都能閃，範圍攻擊閃不掉。擋格：專擋暗器和箭。\n" + \
		"　寨主的下一手打到誰，那人頭上會標出接不接得住。招架打出破綻，就乘勢搶到下一手。\n" + \
		"・護身：隊友挨打時，別的隊友可能撲上來替擋，看彼此的交情與性格；替擋的人用自己的招架方式接。\n" + \
		"・弱點、破綻、乘勢、陰陽震盪：擊中弱點與拆招累積動搖，滿了露出破綻；打出破綻或擊倒敵人就多一手；一陽一陰接連打同一個破綻目標觸發陰陽震盪。\n" + \
		"・全場敵人都在破綻中：可以全隊圍攻或逼降；或照常出招，此時出招不耗氣勢，還能「傾勢」把身上氣勢全灌進一招（每點 +40%）。\n" + \
		"　地品武學傾勢夠多會變招：裂山 3 點化地裂（刀氣掃全場）、5 點化開天；寒江雪 3 點化千山（三劍）、5 點化獨釣（五劍並凍住全場）。"
	if encounter == "iron":
		body += "\n\n首領戰：鐵面刀客。連斬三刀每刀都要一點氣勢才接得住；飛刀打後排；橫掃是範圍攻擊，閃身閃不掉；「斷橋一刀」先盯人再砍，專挑殘血的人。血量過半後出手變快、虛招變多。"
	var v := _open_modal(("斷橋・首領戰 Demo" if encounter == "iron" else "黑風坡・戰鬥 Demo"), body, "數字鍵選按鈕，Esc／右鍵返回。人物用序章造型設定板的淡彩立繪示範選角，場景以程式繪製；人物、地點與數值都是示範用，不是正式設定。")
	_modal_button(v, "開打" if first else "繼續", "", _help_closed.bind(first))

func _help_closed(first: bool) -> void:
	close_modal()
	if first:
		start_battle()

func _restart() -> void:
	get_tree().reload_current_scene()
