extends Node2D
## 槐下驛：獨立成年人物畫面試玩，資料與八歲序章分開。

const StreetSprite = preload("res://street_sprite.gd")
const Appearance = preload("res://appearance.gd")
const MapOverlay = preload("res://street_overlay.gd")
const MiniMap = preload("res://street_minimap.gd")
const CharacterArt = preload("res://character_art.gd")
const CombatScene = preload("res://combat.tscn")
const WorldMaps = preload("res://world_maps.gd")
const HD2D = preload("res://ferry_hd2d.gd")
var hd_view: Control
var hd_enabled := true
var view_toggle: Button
var motto_label: Label
var map_id := "inn"
var map_positions := {"inn": [610, 535], "ferry": [155, 555]}
var background: Sprite2D
var location_name: Label
var minimap_title: Label
const SAVE_PATH := "user://huaixia_scene_v1.json"
var save_path := SAVE_PATH
var player_name := "鄭知遠"
var managed_journey := false
var navigate := true
var hero_label: Label
const GOLD := Color("d2b47d")
const PAPER := Color("eee3cc")
const JADE := Color("a7c9b8")
const LIMITS := {"day": [1, 9999], "money": [0, 9999999], "hp": [1, 100], "inner": [0, 60], "herbs": [0, 99], "quest": [0, 3], "duels": [0, 99999], "wins": [0, 99999], "host_aff": [0, 100], "blade_aff": [0, 100], "minutes": [0, 1439]}
var data := {"day": 1, "money": 120, "hp": 100, "inner": 60, "herbs": 2, "quest": 0, "duels": 0, "wins": 0, "host_aff": 0, "blade_aff": 0, "minutes": 780}
var player := Vector2(610, 535)
const TEAM_LIMITS := {"team_quest": [0, 3], "team_battles": [0, 99999], "team_wins": [0, 99999]}
var field_view: Control
var points := {"hostess": Vector2(365, 420), "blade": Vector2(855, 490), "board": Vector2(700, 362), "exit": Vector2(1160, 448)}
var floor_polygon := PackedVector2Array([Vector2(95, 427), Vector2(396, 366), Vector2(600, 296), Vector2(866, 305), Vector2(1035, 350), Vector2(1200, 344), Vector2(1220, 655), Vector2(1135, 690), Vector2(155, 690), Vector2(80, 585)])
var obstacles := [Rect2(1065, 650, 150, 45), Rect2(15, 570, 106, 150)]
var navigation := AStarGrid2D.new()
var path := PackedVector2Array()
var pending_person := ""
var mode := "world"
var elapsed := 0.0
var stride := 0.0
## 角色移動：帶加減速的速度，到點前自然減速。
var velocity := Vector2.ZERO
var stride_moved := Vector2.ZERO
const WALK_SPEED := 195.0
const WALK_ACCEL := 1500.0
const WALK_DECEL := 2400.0
## 跑步：按住 Shift 移動，或滑鼠雙擊目的地。
const RUN_SPEED := 360.0
const RUN_ACCEL := 2300.0
var running := false
var run_requested := false
var facing := 0
var font: SystemFont
var theme: Theme
var screen: Control
var overlay: Control
var content: VBoxContainer
var quest_panel: PanelContainer
var quest_text: Label
var time_text: Label
var money_text: Label
var location_hint: Label
var status_hp: ProgressBar
var status_inner: ProgressBar
var hp_text: Label
var inner_text: Label
var toast: Label
var toast_left := 0.0
var map_overlay: Node2D
var minimap: Control
var minimap_panel: PanelContainer
var actors: Node2D
var player_actor: Node2D
var portraits: Dictionary = {}
var npc_actors: Dictionary = {}
var conversation: Array = []
var line_index := 0
var speaker := "hostess"
var enemy_hp := 70
var battle_hp := 100
var momentum := 0
var opening := false
var turn := 0
var battle_log := ""
var last_battle_won := false
var combat_view: Control
var battle_animations := true

func box(color: Color, border: Color = GOLD, radius := 6, padding := 14) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = color
	style.border_color = border
	style.set_border_width_all(1)
	style.set_corner_radius_all(radius)
	style.content_margin_left = padding
	style.content_margin_right = padding
	style.content_margin_top = padding
	style.content_margin_bottom = padding
	return style

func _ready() -> void:
	for key in TEAM_LIMITS: data[key] = 0
	data.completed = 0
	data.ferry_herb = 0
	data.ferry_cargo = 0
	save_path = GameSession.active_save_path()
	if not GameSession.player_name.is_empty(): player_name = GameSession.player_name
	var launch := GameSession.launch_request
	GameSession.launch_request = ""
	managed_journey = launch in ["new", "continue"]
	DisplayServer.window_set_title("槐里初探 · 槐下驛")
	font = SystemFont.new()
	font.font_names = PackedStringArray(["Microsoft JhengHei", "Noto Sans CJK TC", "Microsoft YaHei"])
	theme = Theme.new()
	theme.default_font = font
	theme.default_font_size = 18
	theme.set_color("font_color", "Label", PAPER)
	for type in ["Button", "OptionButton"]:
		theme.set_stylebox("normal", type, box(Color("213c33"), Color("677159"), 5, 12))
		theme.set_stylebox("hover", type, box(Color("355a46"), GOLD, 5, 12))
		theme.set_stylebox("pressed", type, box(Color("10291f"), GOLD, 5, 12))
		theme.set_stylebox("focus", type, box(Color(0, 0, 0, 0), PAPER, 5, 0))
		theme.set_color("font_color", type, PAPER)
	theme.set_stylebox("panel", "PanelContainer", box(Color(0.055, 0.095, 0.075, 0.96), Color("807354"), 6, 18))
	theme.set_stylebox("background", "ProgressBar", box(Color("18291f"), Color("3e5140"), 3, 0))
	theme.set_stylebox("fill", "ProgressBar", box(Color("9e6b49"), Color("ba895d"), 3, 0))
	background = Sprite2D.new()
	background.texture = load("res://art/street-v1/inn-courtyard.png")
	background.centered = false
	background.scale = Vector2(1280.0 / background.texture.get_width(), 800.0 / background.texture.get_height())
	add_child(background)
	actors = Node2D.new()
	actors.y_sort_enabled = true
	add_child(actors)
	for id in ["hostess", "blade", "player"]:
		var look: Dictionary = Appearance.defaults()
		look.hair = 0 if id == "player" else 3
		look.body = 3 if id == "hostess" else (4 if id == "blade" else 0)
		look.bust = 3 if id == "hostess" else (2 if id == "blade" else 1)
		look.outfit = 1 if id == "hostess" else 2
		look.cloth_color = 0 if id in ["hostess", "blade"] else 3
		look.accent_color = 5
		look.weapon = 2 if id == "blade" else (1 if id == "player" else 0)
		look.boots = 1
		var actor := StreetSprite.new()
		actors.add_child(actor)
		actor.set_role(id)
		actor.configure(look, {}, "female", 24)
		actor.scale = Vector2(1.35, 1.35)
		if id == "player":
			player_actor = actor
		else:
			npc_actors[id] = actor
			actor.position = points[id]
	map_overlay = MapOverlay.new()
	map_overlay.game = self
	add_child(map_overlay)
	for id in CharacterArt.ROLES:
		portraits[id] = CharacterArt.texture(id, "portrait")
	var layer := CanvasLayer.new()
	add_child(layer)
	screen = Control.new()
	screen.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	screen.mouse_filter = Control.MOUSE_FILTER_IGNORE
	screen.theme = theme
	layer.add_child(screen)
	build_hud()
	overlay = Control.new()
	overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	screen.add_child(overlay)
	overlay.hide()
	build_navigation()
	refresh()
	show_toast("初到槐下驛 · 向掌櫃問路，或到告示牌接下合練。", 6)
	if managed_journey:
		get_tree().auto_accept_quit = false
		get_window().close_requested.connect(request_quit)
		if launch == "continue":
			if not load_game():
				GameSession.flash = "存檔無法讀取，原進度未變更。"
				get_tree().call_deferred("change_scene_to_file", "res://title.tscn")
		else:
			show_sheet("第一程 · 槐下驛", "暮色還早，渡船未開。\n\n先替掌櫃送一封信，向刀客討教，再與行旅合練。等三樁事辦妥，便可到渡口登船。\n\n點人物可自動走近；Esc 開選單，J 查看下一步。")
			content.get_child(2).text = "踏入江湖"
			save_game()

func make_label(parent: Node, text: String, pos: Vector2, extent: Vector2, size := 18, color: Color = PAPER) -> Label:
	var item := Label.new()
	item.position = pos
	item.size = extent
	item.text = text
	item.mouse_filter = Control.MOUSE_FILTER_IGNORE
	item.add_theme_font_size_override("font_size", size)
	item.add_theme_color_override("font_color", color)
	parent.add_child(item)
	return item

func panel(parent: Node, pos: Vector2, extent: Vector2) -> PanelContainer:
	var node := PanelContainer.new()
	node.position = pos
	node.size = extent
	parent.add_child(node)
	return node

func make_button(parent: Node, text: String, action: Callable, width := 0.0) -> Button:
	var item := Button.new()
	item.text = text
	item.custom_minimum_size = Vector2(width, 42)
	item.pressed.connect(func():
		GameSession.tone()
		action.call())
	parent.add_child(item)
	return item

func make_bar(parent: Node, pos: Vector2, extent: Vector2, value: float, maximum: float, color: Color) -> ProgressBar:
	var bar := ProgressBar.new()
	bar.show_percentage = false
	bar.position = pos
	bar.size = extent
	bar.max_value = maximum
	bar.value = value
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bar.add_theme_stylebox_override("fill", box(color, color.lightened(0.1), 3, 0))
	parent.add_child(bar)
	return bar

func build_hud() -> void:
	var top_panel := panel(screen, Vector2(0, 0), Vector2(1280, 78))
	top_panel.add_theme_stylebox_override("panel", box(Color(0.035, 0.075, 0.065, 0.96), Color("645d42"), 0, 0))
	var top := Control.new()
	top.custom_minimum_size = Vector2(1280, 78)
	top_panel.add_child(top)
	make_label(top, "江 湖 行 旅", Vector2(28, 7), Vector2(250, 22), 12, GOLD)
	location_name = make_label(top, "槐里 · 槐下驛", Vector2(28, 25), Vector2(300, 42), 28)
	time_text = make_label(top, "", Vector2(340, 25), Vector2(330, 35), 17, JADE)
	money_text = make_label(top, "", Vector2(735, 25), Vector2(250, 35), 18, GOLD)
	motto_label = make_label(top, "行走江湖，先識人心", Vector2(1020, 27), Vector2(235, 30), 15, Color("a6b6a8"))
	view_toggle = make_button(top, "HD-2D · V 對照", toggle_hd, 218)
	view_toggle.position = Vector2(1030,18)
	view_toggle.hide()
	quest_panel = panel(screen, Vector2(26, 104), Vector2(275, 190))
	var quest_box := VBoxContainer.new()
	quest_box.add_theme_constant_override("separation", 10)
	quest_panel.add_child(quest_box)
	var qtitle := Label.new()
	qtitle.text = "驛 路 小 事"
	qtitle.add_theme_color_override("font_color", GOLD)
	qtitle.add_theme_font_size_override("font_size", 15)
	quest_box.add_child(qtitle)
	quest_text = Label.new()
	quest_text.custom_minimum_size = Vector2(235, 110)
	quest_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	quest_text.add_theme_font_size_override("font_size", 18)
	quest_box.add_child(quest_text)
	var map_panel := panel(screen, Vector2(1056, 99), Vector2(198, 162))
	minimap_panel = map_panel
	map_panel.add_theme_stylebox_override("panel", box(Color(0.05, 0.09, 0.065, 0.92), Color("756b4d"), 5, 7))
	var map_box := VBoxContainer.new()
	map_panel.add_child(map_box)
	var map_title := Label.new()
	minimap_title = map_title
	map_title.text = "槐下驛  ·  周邊"
	map_title.add_theme_font_size_override("font_size", 13)
	map_title.add_theme_color_override("font_color", GOLD)
	map_box.add_child(map_title)
	minimap = MiniMap.new()
	minimap.game = self
	minimap.custom_minimum_size = Vector2(184, 118)
	minimap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	map_box.add_child(minimap)
	var bottom_panel := panel(screen, Vector2(0, 699), Vector2(1280, 101))
	bottom_panel.add_theme_stylebox_override("panel", box(Color(0.035, 0.075, 0.065, 0.98), Color("7d7050"), 0, 0))
	var bottom := Control.new()
	bottom.custom_minimum_size = Vector2(1280, 101)
	bottom_panel.add_child(bottom)
	hero_label = make_label(bottom, player_name, Vector2(27, 4), Vector2(280, 29), 20)
	make_label(bottom, "成年行旅 · 24 歲", Vector2(28, 29), Vector2(245, 16), 11, JADE)
	status_hp = make_bar(bottom, Vector2(28, 45), Vector2(247, 12), 100, 100, Color("a56a50"))
	status_inner = make_bar(bottom, Vector2(28, 68), Vector2(247, 8), 60, 60, Color("638b7b"))
	hp_text = make_label(bottom, "", Vector2(28, 79), Vector2(160, 20), 11, PAPER)
	inner_text = make_label(bottom, "", Vector2(165, 79), Vector2(140, 20), 11, JADE)
	var dock := HBoxContainer.new()
	dock.position = Vector2(325, 724)
	dock.add_theme_constant_override("separation", 9)
	screen.add_child(dock)
	make_button(dock, "行囊  I", show_inventory, 98)
	make_button(dock, "江湖錄  J", show_journal, 115)
	make_button(dock, "人物  C", show_character, 98)
	make_button(dock, "存檔", save_game, 82)
	make_button(dock, "讀檔", load_game, 82)
	make_button(dock, "選單", show_menu, 82)
	make_label(bottom, "WASD 移動 · E 交談\n點人物前往 · F5/F9 存讀檔", Vector2(1010, 22), Vector2(250, 60), 13, Color("a4b6a8"))
	location_hint = make_label(screen, "", Vector2(385, 648), Vector2(555, 42), 17, PAPER)
	location_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	location_hint.add_theme_color_override("font_outline_color", Color(0.02, 0.04, 0.03, 0.95))
	location_hint.add_theme_constant_override("outline_size", 6)
	toast = make_label(screen, "", Vector2(324, 89), Vector2(700, 40), 17, PAPER)
	toast.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	toast.add_theme_color_override("font_shadow_color", Color.BLACK)
	toast.add_theme_constant_override("shadow_offset_x", 1)
	toast.add_theme_constant_override("shadow_offset_y", 2)

func build_navigation() -> void:
	navigation.region = Rect2i(0, 0, 64, 40)
	navigation.cell_size = Vector2(20, 20)
	navigation.offset = Vector2(10, 10)
	navigation.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	navigation.update()
	for x in range(64):
		for y in range(40):
			navigation.set_point_solid(Vector2i(x, y), not walkable(Vector2(x * 20 + 10, y * 20 + 10)))

func walkable(point: Vector2) -> bool:
	return WorldMaps.walkable(map_id, point)

func apply_map(id: String, at: Vector2) -> void:
	map_id = id
	points = WorldMaps.points_for(id)
	floor_polygon = WorldMaps.floor_for(id)
	obstacles = WorldMaps.obstacles_for(id)
	background.texture = load("res://art/ferry-v1/ferry-landing.png" if id == "ferry" else "res://art/street-v1/inn-courtyard.png")
	background.scale = Vector2(1280.0 / background.texture.get_width(), 800.0 / background.texture.get_height())
	for actor in npc_actors.values(): actor.visible = id == "inn"
	player = at
	path.clear()
	pending_person = ""
	stride = 0
	velocity = Vector2.ZERO
	if is_instance_valid(hd_view): hd_view.focus_ready = false
	build_navigation()
	refresh()

func toggle_hd() -> void:
	if map_id != "ferry" or mode != "world": return
	hd_enabled = not hd_enabled
	refresh()

func sync_visual_mode() -> void:
	var active := map_id == "ferry" and hd_enabled
	if active and not is_instance_valid(hd_view):
		hd_view = HD2D.new()
		hd_view.game = self
		hd_view.theme = theme
		add_child(hd_view)
	if is_instance_valid(hd_view): hd_view.set_active(active)
	background.visible = not active
	actors.visible = not active
	map_overlay.visible = not active
	view_toggle.visible = map_id == "ferry"
	motto_label.visible = map_id != "ferry"
	view_toggle.text = "HD-2D · V 對照" if hd_enabled else "原背景 · V 切 3D"

func travel_to(id: String) -> void:
	if mode not in ["world", "sheet"] or id not in WorldMaps.IDS or id == map_id: return
	map_positions[map_id] = [player.x, player.y]
	var destination: Array = map_positions[id]
	apply_map(id, Vector2(float(destination[0]), float(destination[1])))
	pass_time(5)
	close_overlay(false)
	if save_game(): show_toast("抵達河畔渡口 · 可從西側小路返回驛站" if id == "ferry" else "回到槐下驛 · 行程已記下", 5)

func closest_cell(point: Vector2) -> Vector2i:
	var best := Vector2i(30, 26)
	var distance := INF
	for x in range(64):
		for y in range(40):
			var cell := Vector2i(x, y)
			if navigation.is_point_solid(cell):
				continue
			var candidate := Vector2(x * 20 + 10, y * 20 + 10)
			var squared := point.distance_squared_to(candidate)
			if squared < distance:
				distance = squared
				best = cell
	return best

func set_destination(point: Vector2, person := "", run := false) -> void:
	run_requested = run
	if mode != "world":
		return
	pending_person = person
	path = navigation.get_point_path(closest_cell(player), closest_cell(point))
	if path.size() > 0 and player.distance_to(path[0]) < 15:
		path.remove_at(0)
	# 終點用實際點擊位置（而非格子中心），再拉直路徑，去掉 20 px 格子造成的鋸齒折線。
	if walkable(point) and (path.is_empty() or path[path.size() - 1].distance_to(point) < 30):
		if path.is_empty() or path[path.size() - 1].distance_to(point) > 1: path.append(point)
	path = smooth_path(player, path)

## 拉直路徑：從目前位置往後找最遠、中間全程可走的點，只保留轉折處。
func smooth_path(start: Vector2, points_in: PackedVector2Array) -> PackedVector2Array:
	var result := PackedVector2Array()
	var anchor := start
	var i := 0
	while i < points_in.size():
		var j := points_in.size() - 1
		while j > i and not clear_line(anchor, points_in[j]): j -= 1
		result.append(points_in[j])
		anchor = points_in[j]
		i = j + 1
	return result

func clear_line(a: Vector2, b: Vector2) -> bool:
	var steps := maxi(1, int(a.distance_to(b) / 6.0))
	for k in range(steps + 1):
		if not walkable(a.lerp(b, float(k) / steps)): return false
	return true

func nearest() -> String:
	var found := ""
	var best := 83.0
	for key in points:
		var distance := player.distance_to(points[key])
		if distance < best:
			best = distance
			found = key
	return found

func quest_target() -> String:
	if map_id == "ferry": return "boat" if ready_to_depart() else "return"
	if data.team_quest in [1, 2]: return "exit" if data.team_quest == 1 else "board"
	if data.quest == 3 and data.wins == 0: return "blade"
	if data.quest == 3 and data.team_quest == 0: return "board"
	return ["hostess", "blade", "hostess", "exit"][int(data.quest)]

func refresh() -> void:
	location_name.text = "槐里 · 河畔渡口" if map_id == "ferry" else "槐里 · 槐下驛"
	minimap_title.text = "河畔渡口 · 周邊" if map_id == "ferry" else "槐下驛 · 周邊"
	var hour := int(data.minutes / 60)
	time_text.text = "第 %d 日    %02d:%02d    晴 · 微風" % [data.day, hour, int(data.minutes) % 60]
	money_text.text = "銅錢  %d 文" % data.money
	quest_text.text = ["初到槐下驛\n\n◇ 向掌櫃打聽渡口的路。", "一封給渡口的信\n\n◇ 把掌櫃的信交給刀客。", "一封給渡口的信\n\n◇ 回客棧轉告刀客的口信。", "驛路有人情\n\n✓ 書信已送達，已取得路引。\n◇ 可前往渡口，或留驛切磋。 "][int(data.quest)]
	status_hp.value = data.hp
	if data.team_quest in [1, 2]:
		quest_text.text = ["", "林前合練\n\n◇ 前往渡口出口，與行旅合練。", "林前合練\n\n✓ 合練獲勝。\n◇ 到告示牌領取謝禮。", "林前合練\n\n✓ 已領取合練謝禮。\n可繼續送信、切磋或歇腳。"][int(data.team_quest)]
	status_inner.value = data.inner
	if data.quest == 3 and data.team_quest not in [1, 2]:
		if data.wins == 0: quest_text.text = "切磋見真章\n\n◇ 向渡口刀客切磋，獲勝一次。"
		elif data.team_quest == 0: quest_text.text = "並肩同行\n\n◇ 到告示牌接下林前合練。"
		elif data.completed == 0: quest_text.text = "第一程將啟\n\n✓ 驛站諸事已畢。\n◇ 前往渡口登船。"
		else: quest_text.text = "初探篇已完成\n\n✓ 你已踏出江湖第一程。\n可自由切磋，或從選單返回標題。"
	hero_label.text = player_name
	if map_id == "ferry":
		quest_text.text = "河畔渡口\n\n◇ 探索河岸景物，或沿小路返回。" if not ready_to_depart() else "渡船待發\n\n✓ 驛站諸事已畢。\n◇ 到東側碼頭登船。"
		if data.completed == 1: quest_text.text = "初探篇已完成\n\n✓ 江湖第一程已保存。\n可探索河岸，或返回驛站。"
	hp_text.text = "氣血  %d / 100" % data.hp
	inner_text.text = "內息  %d / 60" % data.inner
	player_actor.position = player
	player_actor.running = running
	player_actor.configure(player_actor.look, {}, "female", 24, facing, stride)
	map_overlay.queue_redraw()
	minimap.queue_redraw()
	sync_visual_mode()

func _process(delta: float) -> void:
	elapsed += delta
	if toast_left > 0:
		toast_left -= delta
		toast.modulate.a = minf(1.0, toast_left)
	else:
		toast.modulate.a = 0
	if mode != "world":
		return
	var axis := Vector2(float(Input.is_physical_key_pressed(KEY_D) or Input.is_physical_key_pressed(KEY_RIGHT)) - float(Input.is_physical_key_pressed(KEY_A) or Input.is_physical_key_pressed(KEY_LEFT)), float(Input.is_physical_key_pressed(KEY_S) or Input.is_physical_key_pressed(KEY_DOWN)) - float(Input.is_physical_key_pressed(KEY_W) or Input.is_physical_key_pressed(KEY_UP)))
	var desired := Vector2.ZERO
	var limit := INF
	var shift := Input.is_physical_key_pressed(KEY_SHIFT)
	var top_speed := WALK_SPEED
	if axis != Vector2.ZERO:
		path.clear()
		pending_person = ""
		run_requested = false
		running = shift
		top_speed = RUN_SPEED if running else WALK_SPEED
		desired = axis.normalized() * top_speed
	elif path.size() > 0:
		# 中途點提早轉向（12 px），最後一點依剩餘距離減速停穩。
		while path.size() > 1 and player.distance_to(path[0]) < 12: path.remove_at(0)
		running = run_requested or shift
		top_speed = RUN_SPEED if running else WALK_SPEED
		var to_target := path[0] - player
		var last := path.size() == 1
		var speed := minf(top_speed, to_target.length() * 9.0 + 25.0) if last else top_speed
		desired = to_target.normalized() * speed
		if last: limit = to_target.length()
		if last and to_target.length() < 2.0:
			player = path[0]
			path.remove_at(0)
			desired = Vector2.ZERO
			velocity = Vector2.ZERO
	if desired == Vector2.ZERO and velocity.length() < 20.0:
		running = false
		run_requested = false
	var rate := (RUN_ACCEL if running else WALK_ACCEL) if desired.length() >= velocity.length() else WALK_DECEL
	# 急轉彎時保留速度大小，只轉方向，避免每個轉角都頓一下。
	if desired != Vector2.ZERO and velocity.length() > 40.0 and velocity.angle_to(desired) != 0.0:
		velocity = velocity.rotated(clampf(velocity.angle_to(desired), -12.0 * delta, 12.0 * delta))
	velocity = velocity.move_toward(desired, rate * delta)
	var movement := (velocity * delta).limit_length(limit)
	move_player(movement)
	if delta > 0 and movement.length() > 0.01:
		var actual := stride_moved / delta
		if actual.length() < velocity.length() * 0.5: velocity = actual
	if pending_person != "" and player.distance_to(points[pending_person]) < 75:
		var person := pending_person
		pending_person = ""
		path.clear()
		interact(person)
	var near := nearest()
	location_hint.text = "[ E ]  " + {"hostess": "與掌櫃交談", "blade": "與渡口刀客交談", "board": "查看驛站告示", "exit": "前往渡口", "return": "返回槐下驛", "boat": "查看渡船", "cargo": "查看貨箱", "herb": "查看藥草籃", "water": "眺望江面"}.get(near, "") if near != "" else "點擊地面行走 · 點選景物或人物互動"
	refresh()

func move_player(movement: Vector2) -> void:
	var old := player
	if walkable(player + movement):
		player += movement
	else:
		if walkable(player + Vector2(movement.x, 0)):
			player.x += movement.x
		if walkable(player + Vector2(0, movement.y)):
			player.y += movement.y
	var moved := player - old
	stride_moved = moved
	if moved.length() > 0.1:
		stride += moved.length() * (0.055 if running else 0.07)
		# 朝向遲滯：主軸要明顯大於另一軸（1.25 倍）才換向，斜走時不再左右閃。
		var horizontal := absf(moved.x) > absf(moved.y) * 1.25
		var vertical := absf(moved.y) > absf(moved.x) * 1.25
		var current_ok := (facing == 1 and moved.x > 0) or (facing == 3 and moved.x < 0) or (facing == 0 and moved.y > 0) or (facing == 2 and moved.y < 0)
		if horizontal: facing = 1 if moved.x > 0 else 3
		elif vertical: facing = 0 if moved.y > 0 else 2
		elif not current_ok: facing = (1 if moved.x > 0 else 3) if absf(moved.x) > absf(moved.y) else (0 if moved.y > 0 else 2)
	else:
		stride = 0

func _unhandled_input(event: InputEvent) -> void:
	if mode == "world" and map_id == "ferry" and hd_enabled and is_instance_valid(hd_view):
		if hd_view.handle_mouse(event):
			get_viewport().set_input_as_handled()
			return
	if event is InputEventKey and event.pressed and not event.echo:
		if mode == "world":
			match event.keycode:
				KEY_E: interact(nearest())
				KEY_I: show_inventory()
				KEY_J: show_journal()
				KEY_C: show_character()
				KEY_F5: save_game()
				KEY_F9: load_game()
				KEY_ESCAPE: show_menu()
				KEY_V: toggle_hd()
				KEY_R:
					if map_id == "ferry" and is_instance_valid(hd_view): hd_view.reset_camera()
		elif mode == "dialogue" and event.keycode in [KEY_SPACE, KEY_ENTER]:
			if conversation[line_index].get("choices", []).is_empty():
				advance_line()
		elif event.keycode == KEY_ESCAPE and mode in ["sheet", "dialogue"]:
			close_overlay()
	if mode == "world" and event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		if map_id == "ferry" and hd_enabled and is_instance_valid(hd_view):
			hd_view.pick(event.position, event.double_click)
			return
		var point := get_global_mouse_position()
		if point.y < 80 or point.y > 699:
			return
		for key in points:
			if Rect2(points[key] - Vector2(38, 100), Vector2(90, 125)).has_point(point):
				set_destination(points[key], key, event.double_click)
				return
		if walkable(point):
			set_destination(point, "", event.double_click)

func show_toast(text: String, seconds := 3.5) -> void:
	toast.text = text
	toast.show()
	toast.z_index = 100
	toast_left = seconds
	toast.modulate.a = 1

func clear_overlay() -> void:
	path.clear()
	pending_person = ""
	for child in overlay.get_children():
		overlay.remove_child(child)
		child.queue_free()
	var dim := ColorRect.new()
	dim.color = Color(0.02, 0.04, 0.03, 0.63)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	overlay.add_child(dim)
	overlay.show()
	quest_panel.hide()
	minimap_panel.hide()
	toast.hide()
	location_hint.hide()

func close_overlay(save_progress := true) -> void:
	mode = "world"
	overlay.hide()
	quest_panel.show()
	minimap_panel.show()
	toast.show()
	location_hint.show()
	refresh()
	if managed_journey and save_progress: save_game()

func add_portrait(id: String, at: Vector2, extent: Vector2, subdued := false) -> TextureRect:
	var portrait := TextureRect.new()
	portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	portrait.texture = portraits[id]
	portrait.position = at
	portrait.size = extent
	portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	portrait.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if subdued:
		portrait.modulate = Color(0.65, 0.72, 0.68, 0.65)
	overlay.add_child(portrait)
	return portrait

func open_dialogue(person: String, lines: Array) -> void:
	speaker = person
	conversation = lines
	line_index = 0
	mode = "dialogue"
	render_line()

func render_line() -> void:
	clear_overlay()
	add_portrait(speaker, Vector2(-25, 80), Vector2(415, 680))
	add_portrait("player", Vector2(1030, 140), Vector2(255, 510), true)
	var beat: Dictionary = conversation[line_index]
	var text_panel := panel(overlay, Vector2(318, 554), Vector2(910, 222))
	text_panel.add_theme_stylebox_override("panel", box(Color(0.035, 0.075, 0.06, 0.97), Color("a38a5e"), 5, 18))
	var text_box := VBoxContainer.new()
	text_box.add_theme_constant_override("separation", 12)
	text_panel.add_child(text_box)
	var name_label := Label.new()
	name_label.text = player_name if beat.get("hero", false) else ("掌櫃 · 槐下驛" if speaker == "hostess" else "刀客 · 渡口行旅")
	name_label.add_theme_color_override("font_color", GOLD)
	name_label.add_theme_font_size_override("font_size", 23)
	text_box.add_child(name_label)
	var body := Label.new()
	body.text = beat.text
	body.custom_minimum_size = Vector2(870, 63)
	body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	body.add_theme_font_size_override("font_size", 20)
	text_box.add_child(body)
	var choices := HBoxContainer.new()
	choices.add_theme_constant_override("separation", 12)
	text_box.add_child(choices)
	if beat.get("choices", []).is_empty():
		make_button(choices, "收起話頭" if line_index == conversation.size() - 1 else "繼續  ↵", advance_line, 160)
	else:
		for choice in beat.choices:
			make_button(choices, choice.text, func(): choose_dialogue(choice.id))

func advance_line() -> void:
	if line_index < conversation.size() - 1:
		line_index += 1
		render_line()
	else:
		close_overlay()

func interact(person: String) -> void:
	if map_id == "ferry":
		interact_ferry(person)
		return
	if person == "hostess":
		if data.quest == 0:
			open_dialogue(person, [{"text": "客人，先歇歇腳。往渡口的石橋在修，別照舊路走。"}, {"hero": true, "text": "多謝提醒。我正要去渡口，可有別的路？"}, {"text": "茶棚後的小路能到。若肯順路，把這封信捎給院裡那位刀客——她替我家送過一趟急貨。", "choices": [{"text": "我替妳送去", "id": "accept"}, {"text": "先在驛裡看看", "id": "leave"}]}])
		elif data.quest == 2:
			open_dialogue(person, [{"text": "見著她了？她總把旁人的急事當自己的，也不知道吃口熱飯。", "choices": [{"text": "轉告她的口信", "id": "report"}, {"text": "稍後再說", "id": "leave"}]}])
		else:
			open_dialogue(person, [{"text": ("信送到就好。這一路有人照應，走起來總會踏實些。" if data.quest == 3 else "她就在院子東邊，紅衣裳，帶刀的那位。先替我把信送了吧。"), "choices": [{"text": "歇腳用茶 · 20 文", "id": "rest"}, {"text": "告辭", "id": "leave"}]}])
	elif person == "blade":
		if data.quest == 1:
			open_dialogue(person, [{"text": "找我？若是問渡口的路，順著槐樹影子往東走就對了。"}, {"hero": true, "text": "掌櫃託我捎封信給妳。"}, {"text": "難為她惦記。信給我吧，這趟貨平安到了，我正想回她一句。", "choices": [{"text": "把信交給她", "id": "deliver"}, {"text": "先討教幾招", "id": "duel"}, {"text": "稍後再來", "id": "leave"}]}])
		else:
			open_dialogue(person, [{"text": ("替我告訴掌櫃：船到了，貨也好。下回我請她喝茶。" if data.quest == 2 else "佩劍的人，走路都不太一樣。既然相逢，要不要點到為止，試上幾招？"), "choices": [{"text": "請指教", "id": "duel"}, {"text": "改日再比", "id": "leave"}]}])
	elif person == "board":
		show_team_notice()
	elif person == "exit":
		if ready_to_depart():
			show_sheet("前往渡口", "沿槐樹後的小路便到河岸。\n\n路引與行囊已備妥，到碼頭看看渡船吧。")
			make_button(content, "前往河畔渡口", travel_to.bind("ferry"))
			return
		if data.team_quest == 1:
			show_sheet("林前合練", "幾位行旅已在林前等候，雙方各六人，以點到為止。\n\n勝後回告示牌領取一百二十文；失利可歇腳後重試。\n合練耗時兩刻，氣血與內息會帶回庭院。")
			make_button(content, "與同伴前往合練", start_team_battle)
			make_button(content, "先去渡口走走", travel_to.bind("ferry"))
			return
		show_sheet("渡口在前", "渡船未開，還有幾件事值得辦妥。\n\n" + objective_summary())
		make_button(content, "前往河畔渡口", travel_to.bind("ferry"))

func interact_ferry(person: String) -> void:
	match person:
		"return":
			show_sheet("槐樹後的小路", "沿來路走五分鐘，便是槐下驛。")
			make_button(content, "返回槐下驛", travel_to.bind("inn"))
		"boat":
			if ready_to_depart():
				show_sheet("渡口 · 起行", "掌櫃的路引收妥，刀客也已認下你的身手。\n\n渡船輕輕碰著木樁。等你收好行囊，便可踏上下一程。")
				make_button(content, "登船 · 完成初探篇", complete_journey)
			else: show_sheet("渡船未開", "船邊的繩索還繫著。先把驛站的事辦妥，再來起行。\n\n" + objective_summary())
		"cargo":
			show_sheet("碼頭貨箱", "貨箱的繩結已繫牢，船邊有人向你道了聲謝。" if data.ferry_cargo else "貨箱繩索鬆開，箱蓋在風裡作響。若肯搭把手，船邊的行旅願給三十文謝禮。")
			if data.ferry_cargo == 0: make_button(content, "綁牢貨箱 · 謝禮 30 文", collect_ferry.bind("cargo"))
		"herb":
			show_sheet("路旁藥草籃", "竹籃裡只剩下墊著藥草的乾葉。" if data.ferry_herb else "籃邊留著一份給過路人的藥包，紙上寫著：行路難，備一份在身。")
			if data.ferry_herb == 0: make_button(content, "收下一份藥包", collect_ferry.bind("herb"))
		"water": show_sheet("江風拂面", "水面映著遠岸的柳影。渡船未行，江水卻一刻不停。\n\n你想起院中那些招式，忽然覺得，站穩與出發原來並不相悖。")

func collect_ferry(kind: String) -> void:
	if map_id != "ferry" or mode != "sheet": return
	if kind == "cargo" and data.ferry_cargo == 0:
		data.ferry_cargo = 1
		data.money = mini(9999999, data.money + 30)
		pass_time(10)
	elif kind == "herb" and data.ferry_herb == 0:
		if data.herbs >= 99:
			show_toast("行囊藥包已滿，先用一些再來收取。")
			return
		data.ferry_herb = 1
		data.herbs += 1
	else: return
	close_overlay(false)
	if save_game(): show_toast("貨箱已繫牢 · 銅錢 +30" if kind == "cargo" else "收下藥包 · 藥包 +1", 5)

func ready_to_depart() -> bool:
	return data.quest == 3 and data.wins > 0 and data.team_quest == 3

func objective_summary() -> String:
	return "%s 送達書信並回報掌櫃\n\n%s 與渡口刀客切磋獲勝一次\n\n%s 完成林前合練並領賞\n\n三件事完成後，到渡口登船。" % ["✓" if data.quest == 3 else "◇", "✓" if data.wins > 0 else "◇", "✓" if data.team_quest == 3 else "◇"]

func complete_journey() -> void:
	if mode != "sheet" or map_id != "ferry" or not ready_to_depart(): return
	data.completed = 1
	if not save_game(): return
	GameSession.tone(880)
	show_sheet("初探篇 · 驛路有人情", "渡船離岸，槐樹的影子落在水面。\n\n這一站，你替人捎信，也學會了在刀光前站穩，與陌生人並肩。\n\n行旅：%s　｜　第 %d 日\n單挑獲勝 %d 次　｜　合練獲勝 %d 次\n\n初探篇完成 · 旅程已保存。" % [player_name, data.day, data.wins, data.team_wins])
	content.get_child(2).text = "留在渡口 · 自由行走"
	make_button(content, "返回標題 · 重玩或切換玩家", return_to_title)

func show_team_notice() -> void:
	var notices := ["行旅相約林前合練，邀你與同伴一試身手。\n\n雙方各六人，點到為止。勝後可領謝禮一百二十文，僅領一次。", "你已接下林前合練。\n\n前往庭院東側的渡口出口，與同伴會合。", "林前合練已勝。行旅留下的謝禮，共一百二十文。", "林前合練已完成，謝禮已領取。\n\n仍可從選單進入獨立演武，磨練陣型。"]
	show_sheet("槐下驛 · 合練告示", notices[int(data.team_quest)])
	if data.team_quest == 0: make_button(content, "接下林前合練", accept_team_quest)
	if data.team_quest == 2: make_button(content, "領取謝禮 · 120 文", claim_team_reward)

func accept_team_quest() -> void:
	if mode != "sheet" or data.team_quest != 0: return
	data.team_quest = 1
	close_overlay()
	if save_game(): show_toast("已接下林前合練 · 前往庭院東側渡口出口 · 已存檔", 5)

func claim_team_reward() -> void:
	if mode != "sheet" or data.team_quest != 2: return
	data.team_quest = 3
	data.money = mini(9999999, data.money + 120)
	close_overlay()
	if save_game(): show_toast("林前合練完成 · 謝禮 120 文 · 已存檔", 5)

func start_team_battle() -> void:
	if map_id != "inn" or mode not in ["world", "sheet"] or data.team_quest != 1: return
	mode = "team_battle"
	clear_overlay()
	field_view = load("res://battlefield.tscn").instantiate()
	field_view.game = self
	field_view.mission = true
	field_view.animations = battle_animations
	field_view.model.units[0].hp = int(data.hp)
	field_view.model.units[0].inner = int(data.inner)
	field_view.model.herbs = int(data.herbs)
	field_view.model.units[0].name = player_name
	overlay.add_child(field_view)

func finish_team_battle(view: Control) -> void:
	if mode != "team_battle" or view != field_view or view.busy: return
	var won: bool = view.model.living(1).is_empty()
	data.team_battles = mini(99999, data.team_battles + 1)
	if won:
		data.team_wins = mini(99999, data.team_wins + 1)
		data.team_quest = 2
	var hero: Dictionary = view.model.hero_state()
	data.hp = maxi(15, int(hero.hp))
	data.inner = int(hero.inner)
	data.herbs = int(view.model.herbs)
	pass_time(30)
	view.process_mode = Node.PROCESS_MODE_DISABLED
	overlay.remove_child(view)
	view.queue_free()
	field_view = null
	close_overlay()
	if save_game(): show_toast(("合練獲勝 · 到告示牌領取謝禮" if won else "合練失利 · 可歇腳後再到渡口重試") + " · 已返回並存檔", 6)

func choose_dialogue(id: String) -> void:
	match id:
		"accept":
			if data.quest != 0:
				return
			if data.quest == 0:
				data.quest = 1
				data.host_aff += 2
				pass_time(5)
			open_dialogue("hostess", [{"text": "有勞了。信不重，人情卻要慢慢還。送到了，回來喝口熱茶。"}])
			show_toast("接下委託：一封給渡口的信")
		"deliver":
			if data.quest != 1:
				return
			if data.quest == 1:
				data.quest = 2
				data.blade_aff = mini(100, data.blade_aff + 3)
				pass_time(5)
			open_dialogue("blade", [{"text": "船到了，貨也好。替我把這句話帶回去，她聽了就放心。多謝你跑這一趟。"}])
		"report":
			if data.quest != 2:
				return
			if data.quest == 2:
				data.quest = 3
				data.money += 80
				data.host_aff = mini(100, data.host_aff + 8)
				pass_time(10)
			open_dialogue("hostess", [{"text": "好，好。這八十文權當茶錢，路引也給你。到了渡口，提槐下驛就有人認得。"}])
			show_toast("委託完成 · 銅錢 +80 · 收到渡口路引", 5)
		"rest":
			if data.money >= 20:
				data.money -= 20
				data.hp = 100
				data.inner = 60
				pass_time(60)
				open_dialogue("hostess", [{"text": "茶是熱的，慢慢喝。肩上的行囊，也該放下歇一會兒。"}])
			else:
				open_dialogue("hostess", [{"text": "荷包不便，就先坐坐。等手頭寬裕，再來喝茶也不遲。"}])
		"duel": start_battle()
		_: close_overlay()
	refresh()

func pass_time(minutes: int) -> void:
	data.minutes += minutes
	while data.minutes >= 1440:
		data.minutes -= 1440
		data.day += 1

func show_sheet(title: String, text: String) -> void:
	mode = "sheet"
	clear_overlay()
	var sheet := panel(overlay, Vector2(310, 170), Vector2(660, 450))
	content = VBoxContainer.new()
	content.add_theme_constant_override("separation", 12)
	sheet.add_child(content)
	var heading := Label.new()
	heading.text = title
	heading.add_theme_font_size_override("font_size", 29)
	heading.add_theme_color_override("font_color", GOLD)
	content.add_child(heading)
	var body := Label.new()
	body.text = text
	body.custom_minimum_size = Vector2(590, 0)
	body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(610, 220)
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	content.add_child(scroll)
	scroll.add_child(body)
	make_button(content, "回到渡口  Esc" if map_id == "ferry" else "回到庭院  Esc", close_overlay)

func available() -> bool:
	return mode == "world"

func show_inventory() -> void:
	if not available():
		return
	var letter := "掌櫃的信 × 1" if data.quest == 1 else ("渡口路引 × 1" if data.quest == 3 else "暫無委託物件")
	show_sheet("行囊", "銅錢   %d 文\n\n藥包   %d 份 · 每份恢復 25 氣血\n\n%s\n\n行走江湖，東西不必多，能用上才要緊。" % [data.money, data.herbs, letter])
	var use := make_button(content, "服用藥包", func():
		if data.herbs > 0 and data.hp < 100:
			data.herbs -= 1
			data.hp = mini(100, data.hp + 25)
			close_overlay()
			show_inventory())
	use.disabled = data.herbs <= 0 or data.hp >= 100
	var buy := make_button(content, "添購藥包 · 15 文", func():
		if data.money < 15 or data.herbs >= 99: return
		data.money -= 15
		data.herbs += 1
		close_overlay()
		show_inventory())
	buy.disabled = data.money < 15 or data.herbs >= 99
	make_button(content, "靜坐調息 · 兩個時辰", meditate)

func meditate() -> void:
	if mode != "sheet": return
	data.hp = mini(100, data.hp + 50)
	data.inner = mini(60, data.inner + 30)
	pass_time(240)
	close_overlay()
	if not managed_journey or save_game(): show_toast("靜坐四小時 · 氣血恢復 50、內息恢復 30", 5)

func show_journal() -> void:
	if not available():
		return
	var entries := "◇ 初到槐下驛，掌櫃提醒石橋正在修繕。"
	if data.quest >= 1:
		entries += "\n\n✓ 接下送信之託，前往院中尋找渡口刀客。"
	if data.quest >= 2:
		entries += "\n\n✓ 信已交到。口信：船到了，貨也好。"
	if data.quest >= 3:
		entries += "\n\n✓ 回報掌櫃，獲得八十文與渡口路引。"
	if data.team_quest > 0:
		entries += "\n\n" + ["", "◇ 林前合練：前往渡口出口。", "✓ 林前合練獲勝：到告示牌領謝禮。", "✓ 林前合練完成，已領謝禮一百二十文。"][int(data.team_quest)]
	show_sheet("江湖錄 · 初探篇", objective_summary() + "\n\n" + entries)

func show_character() -> void:
	if not available():
		return
	show_sheet(player_name + " · 成年行旅", "年齡   24 歲     ｜     佩劍行旅\n\n氣血   %d / 100     內息   %d / 60\n\n切磋   %d 場     勝   %d 場\n\n掌櫃交情   %d     刀客交情   %d\n\n沉著觀察，遇事先問緣由。" % [data.hp, data.inner, data.duels, data.wins, data.host_aff, data.blade_aff])
	var sheet: PanelContainer = content.get_parent()
	sheet.position = Vector2(480, 150)
	sheet.size = Vector2(660, 450)
	add_portrait("player", Vector2(36, 95), Vector2(330, 625))

func show_menu() -> void:
	if not available():
		return
	show_sheet("行旅選單", "先坐一坐，再走下一程。\n目前玩家：" + player_name)
	content.get_child(1).custom_minimum_size.y = 65
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 12)
	grid.add_theme_constant_override("v_separation", 12)
	content.add_child(grid)
	make_button(grid, "操作說明", show_help, 294)
	make_button(grid, "遊戲設定", show_settings, 294)
	make_button(grid, "試作與美術樣片", show_extras, 294)
	make_button(grid, "保存目前進度", save_game, 294)
	make_button(grid, "存檔並返回標題", return_to_title, 294)
	make_button(grid, "離開遊戲", request_quit, 294)

func show_help() -> void:
	show_sheet("行旅指南", "點地面前往，點人物自動走近交談。\nWASD／方向鍵移動，E 互動。\nI 行囊、J 江湖錄、C 人物、Esc 選單。\nF5 存檔、F9 讀檔。\n\n單挑：蓄力用架招、架招用佯攻、直拳用迎擊；拆招後追擊。\n隊伍戰：近戰打前排，遠擊可打後排；打破綻後追擊或接力。用藥、換位、替補消耗一次行動。\n\n" + objective_summary())

func show_settings() -> void:
	show_sheet("遊戲設定", "")
	content.get_child(1).custom_minimum_size.y = 12
	GameSession.settings_controls(content, close_overlay)

func show_extras() -> void:
	show_sheet("試作與美術樣片", "獨立演武與美術展示，不影響初探篇任務。")
	content.get_child(1).custom_minimum_size.y = 60
	make_button(content, "六人隊伍 · 立體戰場", show_battlefield)
	make_button(content, "全身角色 · 假 3D 對照", show_volume_demo)
	make_button(content, "側身出劍 · 動作樣片", show_sword_turn)
	make_button(content, "前往序章與捏人原型", func():
		save_game()
		get_tree().change_scene_to_file("res://main.tscn"))

func return_to_title() -> void:
	if mode not in ["world", "sheet"]: return
	if not save_game(): return
	get_tree().auto_accept_quit = true
	if navigate: get_tree().change_scene_to_file("res://title.tscn")

func request_quit() -> void:
	var confirm := ConfirmationDialog.new()
	confirm.title = "離開槐里初探？"
	confirm.dialog_text = "未完成的交談或戰鬥不會保存，將從上次記錄繼續。" if mode not in ["world", "sheet"] else "離開前會保存目前行程。"
	confirm.ok_button_text = "確認離開"
	confirm.cancel_button_text = "繼續遊戲"
	confirm.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(confirm)
	get_tree().paused = true
	confirm.canceled.connect(func():
		get_tree().paused = false
		confirm.queue_free())
	confirm.confirmed.connect(func():
		get_tree().paused = false
		confirm.queue_free()
		if mode in ["world", "sheet"] and not save_game(): return
		get_tree().quit())
	confirm.popup_centered(Vector2i(520, 180))

func show_volume_demo() -> void:
	mode = "sheet"
	clear_overlay()
	var demo: Control = load("res://volume_demo.tscn").instantiate()
	demo.game = self
	overlay.add_child(demo)

func show_battlefield() -> void:
	mode = "sheet"
	clear_overlay()
	var demo: Control = load("res://battlefield.tscn").instantiate()
	demo.game = self
	overlay.add_child(demo)

func show_sword_turn() -> void:
	mode = "sheet"
	clear_overlay()
	var demo: Control = load("res://sword_turn_demo.tscn").instantiate()
	demo.game = self
	overlay.add_child(demo)

func start_battle() -> void:
	if map_id != "inn" or mode == "battle": return
	mode = "battle"
	battle_hp = int(data.hp)
	enemy_hp = 70
	momentum = 0
	opening = false
	turn = 0
	battle_log = "點到為止。先看她的起手，再決定怎麼接。"
	clear_overlay()
	combat_view = CombatScene.instantiate()
	combat_view.game = self
	combat_view.animations_enabled = battle_animations
	overlay.add_child(combat_view)
	render_battle()

func render_battle() -> void:
	if is_instance_valid(combat_view):
		combat_view.sync()

func battle_action(action: String) -> void:
	if mode == "battle" and is_instance_valid(combat_view):
		combat_view.request(action)

func resolve_battle_action(action: String) -> void:
	if mode != "battle":
		return
	if opening:
		if action != "follow":
			return
		enemy_hp = maxi(0, enemy_hp - 18 - momentum)
		opening = false
		momentum = maxi(0, momentum - 2)
		turn += 1
		battle_log = "你踏入空隙，劍鞘點中她的護腕。她笑了一聲，收刀退步。"
	elif action == "heal":
		if data.herbs <= 0 or battle_hp >= 100:
			return
		data.herbs -= 1
		battle_hp = mini(100, battle_hp + 25) - 6
		turn += 1
		battle_log = "服下藥包，氣血漸平。對方趁你回氣，輕點一刀。"
	else:
		if action not in ["attack", "guard", "feint"]:
			return
		if action == ["guard", "feint", "attack"][turn % 3]:
			enemy_hp = maxi(0, enemy_hp - 12)
			momentum = mini(10, momentum + 3)
			opening = true
			battle_log = "拆招成功。她的重心一偏，你已佔住下一步。"
		else:
			enemy_hp = maxi(0, enemy_hp - (4 if action == "guard" else 8))
			battle_hp = maxi(0, battle_hp - (6 if action == "guard" else 14))
			turn += 1
			battle_log = "你先出了手，卻沒接住她的後招。護腕一震，兩人各退一步。"
	if battle_hp <= 0:
		if battle_animations: combat_view.show_result(false)
		else: finish_battle(false)
	elif enemy_hp <= 0:
		if battle_animations: combat_view.show_result(true)
		else: finish_battle(true)
	else:
		render_battle()

func finish_battle(won: bool) -> void:
	if mode != "battle":
		return
	data.duels += 1
	if won:
		data.wins += 1
	data.hp = maxi(15, battle_hp)
	data.blade_aff = mini(100, data.blade_aff + (5 if won else 2))
	last_battle_won = won
	pass_time(30)
	open_dialogue("blade", [{"text": ("好眼力。你這幾步，倒叫我下回得認真些了。" if won else "別急。看清我肩膀往哪邊動，再決定出手。喝口茶，改日再比。") + "\n\n切磋結束 · 交情增加，片刻光景已過。"}])
	refresh()

func save_game() -> bool:
	if mode not in ["world", "sheet"]:
		show_toast("先把眼前的交談或切磋完成，再存下這段行程。")
		return false
	var file := FileAccess.open(save_path + ".tmp", FileAccess.WRITE)
	if file == null:
		show_toast("存檔未成功，請檢查儲存空間後手動存檔。")
		return false
	map_positions[map_id] = [player.x, player.y]
	file.store_string(JSON.stringify({"version": 4, "state": data, "player_name": player_name, "position": [player.x, player.y], "location": map_id, "locations": map_positions}))
	file.close()
	if DirAccess.rename_absolute(save_path + ".tmp", save_path) == OK:
		show_toast("這段行程，已經記下。")
		return true
	else:
		show_toast("存檔未成功，原存檔仍保留；請稍後手動存檔。")
		return false

func valid_save(value: Variant) -> bool:
	if not value is Dictionary or (value.get("version") != 1 and value.get("version") != 2 and value.get("version") != 3 and value.get("version") != 4) or not value.get("state") is Dictionary:
		return false
	for key in LIMITS:
		var number: Variant = value.state.get(key)
		if not (number is int or number is float) or not is_finite(float(number)) or number != int(number):
			return false
		if number < LIMITS[key][0] or number > LIMITS[key][1]:
			return false
	if value.state.wins > value.state.duels:
		return false
	if value.version >= 2:
		for key in TEAM_LIMITS:
			var number: Variant = value.state.get(key)
			if not (number is int or number is float) or not is_finite(float(number)): return false
			if number < TEAM_LIMITS[key][0] or number > TEAM_LIMITS[key][1] or number != int(number): return false
		if value.state.team_wins > value.state.team_battles: return false
		if (value.state.team_quest >= 2) != (value.state.team_wins > 0): return false
	if value.version >= 3:
		if not GameSession.valid_name(value.get("player_name")): return false
		var completed: Variant = value.state.get("completed")
		if not (completed is int or completed is float) or (completed != 0 and completed != 1): return false
		if completed == 1 and (value.state.quest != 3 or value.state.wins < 1 or value.state.team_quest != 3): return false
	var location := "inn"
	if value.version == 4:
		var saved_location: Variant = value.get("location")
		if not saved_location is String or saved_location not in WorldMaps.IDS: return false
		location = saved_location
		if not value.get("locations") is Dictionary: return false
		for id in WorldMaps.IDS:
			if not WorldMaps.valid_point(id, value.locations.get(id)): return false
		for key in ["ferry_herb", "ferry_cargo"]:
			var flag: Variant = value.state.get(key)
			if not (flag is int or flag is float) or (flag != 0 and flag != 1): return false
	return WorldMaps.valid_point(location, value.get("position"))

func load_game() -> bool:
	if mode not in ["world", "sheet"]:
		return false
	if not FileAccess.file_exists(save_path):
		show_toast("還沒有記下這一站的行程。")
		return false
	var parser := JSON.new()
	if parser.parse(FileAccess.get_file_as_string(save_path)) != OK:
		show_toast("這份行程記錄不完整，未載入。")
		return false
	var saved: Variant = parser.data
	if not valid_save(saved):
		show_toast("這份行程記錄不完整，未載入。")
		return false
	for key in LIMITS:
		data[key] = int(saved.state[key])
	for key in TEAM_LIMITS:
		data[key] = int(saved.state[key]) if saved.version >= 2 else 0
	data.completed = int(saved.state.completed) if saved.version >= 3 else 0
	if saved.version >= 3: player_name = saved.player_name
	for key in ["ferry_herb", "ferry_cargo"]: data[key] = int(saved.state[key]) if saved.version == 4 else 0
	map_positions = saved.locations.duplicate(true) if saved.version == 4 else {"inn": [610, 535], "ferry": [155, 555]}
	var location: String = saved.location if saved.version == 4 else "inn"
	apply_map(location, Vector2(float(saved.position[0]), float(saved.position[1])))
	path.clear()
	pending_person = ""
	close_overlay()
	show_toast("回到記下的那一刻。")
	return true
