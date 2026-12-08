extends Control
## 同一美術的即時對照。也可獨立執行，不存寫遊戲進度。
const Actor = preload("res://combat_actor.gd")
var game: Node
var flat: Node2D
var volume: Node2D
var clock := 0.0
var busy := false
var right_title: Label
var actions: Array[Button] = []

func label_at(text: String, at: Vector2, extent: Vector2, font_size := 20, color := Color("eee3cc")) -> Label:
	var item := Label.new()
	item.text = text
	item.position = at
	item.size = extent
	item.add_theme_font_size_override("font_size", font_size)
	item.add_theme_color_override("font_color", color)
	item.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(item)
	return item

func _ready() -> void:
	if not is_instance_valid(game): get_window().title = "槐里初探 · 全身假 3D 對照"
	var font := SystemFont.new()
	font.font_names = PackedStringArray(["Microsoft JhengHei", "Noto Sans CJK TC", "Microsoft YaHei"])
	theme = Theme.new()
	theme.default_font = font
	theme.default_font_size = 18
	for style_name in ["normal", "hover", "pressed", "focus"]:
		var style := StyleBoxFlat.new()
		style.bg_color = Color("335447") if style_name == "hover" else Color("1d352c")
		style.border_color = Color("82775b")
		style.set_border_width_all(1)
		style.set_corner_radius_all(5)
		theme.set_stylebox(style_name, "Button", style)
	var backdrop := TextureRect.new()
	backdrop.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	backdrop.texture = load("res://art/street-v1/inn-courtyard.png")
	backdrop.size = Vector2(1280, 800)
	add_child(backdrop)
	var dark := ColorRect.new()
	dark.color = Color(0.02, 0.04, 0.035, 0.81)
	dark.size = Vector2(1280, 800)
	dark.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(dark)
	label_at("全身角色 · 假 3D 演出試作", Vector2(36, 22), Vector2(1100, 45), 30, Color("d2b47d"))
	label_at("同一張角色素材，對照呼吸、重心、衣髮擺動、受光和接地陰影", Vector2(36, 75), Vector2(1180, 30), 19)
	for i in range(2):
		var card := Panel.new()
		card.position = Vector2(30 + i * 625, 125)
		card.size = Vector2(595, 550)
		var style := StyleBoxFlat.new()
		style.bg_color = Color(0.07, 0.105, 0.085, 0.55)
		style.border_color = Color("616952")
		style.set_border_width_all(1)
		style.set_corner_radius_all(8)
		card.add_theme_stylebox_override("panel", style)
		card.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(card)
		var title := label_at("原本 · 平面顯示" if i == 0 else "假 3D · 立體演出", Vector2(60 + i * 625, 143), Vector2(520, 32), 22, Color("a7c9b8"))
		if i == 1: right_title = title
		var actor := Actor.new()
		add_child(actor)
		actor.configure("player")
		actor.position = Vector2(320 + i * 625, 649)
		actor.scale *= 1.19
		actor.pseudo3d = i == 1
		actor.update_volume()
		if i == 0: flat = actor
		else: volume = actor
	var row := HBoxContainer.new()
	row.position = Vector2(36, 696)
	row.add_theme_constant_override("separation", 12)
	add_child(row)
	for pair in [["出劍", "attack"], ["架招", "defend"], ["受擊", "damage"], ["回氣", "cast"]]:
		var action: String = pair[1]
		var button := Button.new()
		button.text = pair[0]
		button.custom_minimum_size = Vector2(143, 44)
		button.pressed.connect(func(): play_pose(action))
		row.add_child(button)
		actions.append(button)
	var switch := Button.new()
	switch.text = "立體演出 開／關"
	switch.custom_minimum_size = Vector2(230, 44)
	switch.pressed.connect(func(): set_volume(not volume.pseudo3d))
	row.add_child(switch)
	var back := Button.new()
	back.text = "回到庭院"
	back.custom_minimum_size = Vector2(210, 44)
	back.pressed.connect(func():
		if is_instance_valid(game): game.close_overlay()
		else: get_tree().change_scene_to_file("res://street.tscn"))
	row.add_child(back)
	var turn := Button.new()
	turn.text = "側身出劍"
	turn.custom_minimum_size = Vector2(130, 44)
	turn.pressed.connect(func():
		if is_instance_valid(game): game.show_sword_turn()
		else: get_tree().change_scene_to_file("res://sword_turn_demo.tscn"))
	row.add_child(turn)
	label_at("移動滑鼠改變右側受光；此版為 2D 網格演出，沒有任意轉身的 3D 模型。", Vector2(36, 757), Vector2(1200, 28), 17, Color("b1b9a4"))

func set_volume(value: bool) -> void:
	volume.pseudo3d = value
	volume.update_volume()
	right_title.text = "假 3D · 立體演出" if value else "假 3D · 演出已關閉"

func _process(delta: float) -> void:
	clock += delta
	if not is_instance_valid(volume): return
	var pointer := clampf((get_local_mouse_position().x - 640) / 640.0, -1.0, 1.0)
	volume.light_sweep = sin(clock * 0.65) * 0.45 + pointer * 0.4
	if not busy:
		volume.lean = sin(clock * 0.8) * 0.27

func play_pose(pose: String) -> void:
	if busy: return
	busy = true
	for button in actions: button.disabled = true
	flat.set_pose(pose)
	volume.set_pose(pose)
	var movement := create_tween()
	movement.tween_property(volume, "lean", -0.65 if pose == "damage" else 0.8, 0.22)
	movement.tween_interval(0.45)
	movement.tween_property(volume, "lean", 0.0, 0.25)
	await movement.finished
	flat.set_pose("idle")
	volume.set_pose("idle")
	for button in actions: button.disabled = false
	busy = false
