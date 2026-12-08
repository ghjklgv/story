extends Control
const Motion = preload("res://sword_motion.gd")
const Previous = preload("res://combat_actor.gd")
var game: Node
var actor: Node2D
var previous: Node2D
var playing := true
var speed := 1.0
var remaining := 0.0
var stage_label: Label
var slider: HSlider
var play_button: Button
var speed_button: Button

func label_at(text: String, at: Vector2, extent: Vector2, size := 20, color := Color("eee3cc")) -> Label:
	var label := Label.new()
	label.text = text
	label.position = at
	label.size = extent
	label.add_theme_font_size_override("font_size", size)
	label.add_theme_color_override("font_color", color)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(label)
	return label

func button_at(text: String, at: Vector2, width: float, callback: Callable) -> Button:
	var button := Button.new()
	button.text = text
	button.position = at
	button.size = Vector2(width, 44)
	button.pressed.connect(callback)
	add_child(button)
	return button

func _ready() -> void:
	if not is_instance_valid(game): get_window().title = "槐里初探 · 側身出劍動作樣片"
	var font := SystemFont.new()
	font.font_names = PackedStringArray(["Microsoft JhengHei", "Noto Sans CJK TC", "Microsoft YaHei"])
	theme = Theme.new()
	theme.default_font = font
	theme.default_font_size = 18
	for name in ["normal", "hover", "pressed", "focus"]:
		var style := StyleBoxFlat.new()
		style.bg_color = Color("355548") if name == "hover" else Color("203a30")
		style.border_color = Color("817357")
		style.set_border_width_all(1)
		style.set_corner_radius_all(5)
		theme.set_stylebox(name, "Button", style)
	var background := TextureRect.new()
	background.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	background.texture = load("res://art/street-v1/inn-courtyard.png")
	background.size = Vector2(1280, 800)
	add_child(background)
	var dim := ColorRect.new()
	dim.color = Color(0.02, 0.04, 0.035, 0.84)
	dim.size = Vector2(1280, 800)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(dim)
	label_at("側身出劍 · 動作樣片", Vector2(36, 22), Vector2(1100, 45), 30, Color("d2b47d"))
	label_at("觀察肩腰轉向、手臂前後遮擋，以及出劍後回身收勢", Vector2(36, 74), Vector2(1160, 30), 19)
	for i in range(2):
		var card := Panel.new()
		card.position = Vector2(30 + i * 625, 125)
		card.size = Vector2(595, 540)
		var border := StyleBoxFlat.new()
		border.bg_color = Color(0.08, 0.12, 0.09, 0.5)
		border.border_color = Color("5b6850")
		border.set_border_width_all(1)
		border.set_corner_radius_all(8)
		card.add_theme_stylebox_override("panel", border)
		card.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(card)
	label_at("前版 · 單一姿態微動", Vector2(58, 145), Vector2(540, 33), 22, Color("a7c9b8"))
	label_at("新版 · 側身出劍 → 回身收勢", Vector2(683, 145), Vector2(540, 33), 22, Color("a7c9b8"))
	previous = Previous.new()
	add_child(previous)
	previous.configure("player")
	previous.position = Vector2(320, 640)
	previous.scale = Vector2.ONE * 1.12
	actor = Motion.new()
	add_child(actor)
	actor.position = Vector2(936, 640)
	stage_label = label_at("", Vector2(680, 186), Vector2(540, 30), 18, Color("d2b47d"))
	play_button = button_at("暫停", Vector2(36, 693), 135, toggle_play)
	button_at("重播", Vector2(184, 693), 135, restart)
	speed_button = button_at("速度 1×", Vector2(332, 693), 150, toggle_speed)
	button_at("下一幀", Vector2(495, 693), 135, step)
	button_at("回到庭院", Vector2(1037, 693), 205, func():
		if is_instance_valid(game): game.close_overlay()
		else: get_tree().change_scene_to_file("res://street.tscn"))
	slider = HSlider.new()
	slider.position = Vector2(653, 704)
	slider.size = Vector2(350, 22)
	slider.min_value = 0
	slider.max_value = 8
	slider.step = 1
	slider.value_changed.connect(func(value: float):
		playing = false
		seek_frame(int(value)))
	add_child(slider)
	label_at("九個重畫關鍵姿態 · 可暫停、慢播或逐幀檢查；尚非連續高幀率動畫。", Vector2(36, 755), Vector2(1200, 28), 17, Color("b1b9a4"))
	seek_frame(0)

func seek_frame(index: int) -> void:
	actor.set_frame(index)
	remaining = Motion.DURATIONS[actor.frame_index]
	stage_label.text = "%02d / 09   %s" % [actor.frame_index + 1, Motion.STAGES[actor.frame_index]]
	slider.set_value_no_signal(actor.frame_index)
	play_button.text = "暫停" if playing else "播放"

func toggle_play() -> void:
	playing = not playing
	play_button.text = "暫停" if playing else "播放"

func toggle_speed() -> void:
	speed = 0.45 if speed == 1.0 else 1.0
	speed_button.text = "速度 0.45×" if speed < 1 else "速度 1×"

func restart() -> void:
	playing = true
	seek_frame(0)

func step() -> void:
	playing = false
	seek_frame((actor.frame_index + 1) % 9)

func _process(delta: float) -> void:
	if not playing or not is_instance_valid(actor): return
	remaining -= delta * speed
	# Preserve elapsed time through variable frame holds.
	while remaining <= 0:
		var overshoot := remaining
		seek_frame((actor.frame_index + 1) % 9)
		remaining += overshoot
