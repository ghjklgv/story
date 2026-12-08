extends Control

const Appearance = preload("res://appearance.gd")
const PixelActor = preload("res://pixel_actor.gd")
var look := Appearance.defaults()
var traits: Dictionary = {}
var gender := "male"
var age := 8
var show_pixel := true
var facing := 0
var walking := false
var elapsed := 0.0
var pixel: Node2D

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	clip_contents = true
	pixel = PixelActor.new()
	add_child(pixel)

func _process(delta: float) -> void:
	if walking:
		elapsed += delta * 9
		queue_redraw()
	pixel.visible = show_pixel
	if show_pixel:
		pixel.position = Vector2(size.x - 66, size.y - 44)
		pixel.scale = Vector2(1.5, 1.5)
		pixel.configure(look, traits, gender, age, facing, elapsed if walking else 0.0)

func _draw() -> void:
	var center := Vector2(size.x * (0.36 if show_pixel else 0.5), size.y - 43)
	draw_rect(Rect2(Vector2.ZERO, size), Color("142625"))
	for x in range(20, int(size.x), 30):
		draw_line(Vector2(x, 12), Vector2(x, size.y - 10), Color("203431"))
	for y in range(15, int(size.y), 30):
		draw_line(Vector2(10, y), Vector2(size.x - 10, y), Color("203431"))
	draw_arc(center + Vector2(0, -90), 132, PI, TAU, 64, Color("53635a"), 1, true)
	draw_line(center + Vector2(-145, 5), center + Vector2(145, 5), Color("9a855f"), 1)
	var zoom := minf((size.y - 65) / (213.0 if age >= 18 else 152.0), 2.0)
	Appearance.paint(self, look, center, zoom, facing, elapsed if walking else 0.0, traits, gender, age)
