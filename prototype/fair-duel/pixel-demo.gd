extends Node3D

const LOCATION := preload("res://scenery/huaili-old-locust.tscn")
const PUSH := preload("res://assets/pixel-duel/zheng-push.png")
const BLOCK := preload("res://assets/pixel-duel/shitou-block.png")
const TIMING := preload("res://assets/pixel-duel/timing.json")
const FOOT_Y := 479
const SCALE := 3
var fighters: Array[Sprite2D] = []
var action := Button.new()
var playing := false
var frame_index := 0
var elapsed_ms := 0.0

func _ready() -> void:
	var square := LOCATION.instantiate()
	add_child(square)
	square.get_node("ClearingView").make_current()
	var ui := CanvasLayer.new()
	add_child(ui)
	for entry in [[PUSH,405],[BLOCK,540]]:
		var fighter := Sprite2D.new()
		fighter.texture = entry[0]
		fighter.hframes = int(TIMING.data.columns)
		fighter.centered = false
		fighter.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		fighter.scale = Vector2.ONE*SCALE
		fighter.position = Vector2(entry[1],FOOT_Y-90*SCALE)
		ui.add_child(fighter)
		fighters.append(fighter)
		var shade := Polygon2D.new()
		var foot := Vector2(fighter.position.x+55*SCALE,FOOT_Y)
		var points := PackedVector2Array()
		for i in range(40):
			var angle := TAU*i/40
			points.append(foot+Vector2(cos(angle)*43,sin(angle)*7))
		shade.polygon = points
		shade.color = Color(0.12,0.10,0.08,.34)
		shade.z_index = -1
		ui.add_child(shade)
	var band := ColorRect.new()
	band.color = Color("#151d1cef")
	band.position = Vector2(0,617)
	band.size = Vector2(1280,103)
	ui.add_child(band)
	var title := Label.new()
	title.text = "槐里  ·  老槐樹下"
	title.position = Vector2(48,25)
	title.add_theme_font_override("font",preload("res://assets/duel-serif.ttf"))
	title.add_theme_font_size_override("font_size",30)
	band.add_child(title)
	action.text = "推一把    [1]"
	action.position = Vector2(958,21)
	action.size = Vector2(270,60)
	action.add_theme_font_override("font",preload("res://assets/duel-serif.ttf"))
	action.add_theme_font_size_override("font_size",23)
	action.pressed.connect(start)
	band.add_child(action)
	start()

func start() -> void:
	if playing: return
	playing = true
	action.disabled = true
	frame_index = 0
	elapsed_ms = 0
	show_frame()

func show_frame() -> void:
	for fighter in fighters:
		fighter.frame = frame_index

func _process(delta: float) -> void:
	if not playing: return
	elapsed_ms += delta*1000
	while elapsed_ms >= float(TIMING.data.duration_ms[frame_index]):
		elapsed_ms -= float(TIMING.data.duration_ms[frame_index])
		frame_index += 1
		if frame_index >= int(TIMING.data.columns):
			frame_index = 0
			playing = false
			action.disabled = false
			show_frame()
			return
		show_frame()

func _unhandled_key_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode in [KEY_1,KEY_SPACE]:
			start()
			get_viewport().set_input_as_handled()
