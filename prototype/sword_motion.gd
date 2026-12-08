extends Node2D
## 真正不同朝向的九個手繪關鍵姿態；固定圖格與腳底基準，無交叉淡化。
const PATH := "res://art/sword-turn-v1/investigator-turn.png"
const STAGES := ["待機", "重心後移", "側身蓄勢", "轉腰送劍", "側身出劍", "隨勢回轉", "抽劍回身", "收勢", "回到待機"]
const DURATIONS := [0.42, 0.12, 0.10, 0.085, 0.12, 0.10, 0.14, 0.16, 0.38]
var frames: Array[AtlasTexture] = []
var sprite := Sprite2D.new()
var frame_index := 0
var sheet: Texture2D
var draw_scale := 1.0
var ground_rows: Array[float] = []
var silhouette_bounds: Array[Rect2i] = []

func visible_bounds(source: Image, region: Rect2i) -> Rect2i:
	# Ignore near-transparent generator specks when registering the soles.
	# The displayed image remains intact; this only computes placement metadata.
	var lower := region.size
	var upper := Vector2i(-1, -1)
	for y in range(region.size.y):
		for x in range(region.size.x):
			if source.get_pixel(region.position.x + x, region.position.y + y).a > 0.3:
				lower.x = mini(lower.x, x)
				lower.y = mini(lower.y, y)
				upper.x = maxi(upper.x, x)
				upper.y = maxi(upper.y, y)
	return Rect2i(lower, upper - lower + Vector2i.ONE) if upper.x >= 0 else Rect2i()

func _ready() -> void:
	sprite.centered = false
	add_child(sprite)
	sheet = load(PATH)
	var source := sheet.get_image()
	var size := Vector2(sheet.get_size()) / 3.0
	for index in range(9):
		var frame := AtlasTexture.new()
		frame.atlas = sheet
		frame.region = Rect2(Vector2(index % 3, int(index / 3)) * size, size)
		frames.append(frame)
		var used := visible_bounds(source, Rect2i(frame.region))
		silhouette_bounds.append(used)
		ground_rows.append(float(used.end.y))
	var first_bounds := silhouette_bounds[0]
	draw_scale = 410.0 / maxf(first_bounds.size.y, 1)
	sprite.scale = Vector2.ONE * draw_scale
	set_frame(0)

func set_frame(index: int) -> void:
	frame_index = clampi(index, 0, 8)
	if not frames.is_empty():
		sprite.texture = frames[frame_index]
		sprite.position = Vector2(-frames[frame_index].region.size.x * 0.48, -ground_rows[frame_index]) * draw_scale
	queue_redraw()

func _draw() -> void:
	draw_set_transform(Vector2(8, 3), 0, Vector2(1, 0.18))
	for i in range(10, 0, -1):
		draw_circle(Vector2.ZERO, 53 + i * 4.0, Color(0.02, 0.025, 0.02, 0.013))
	draw_set_transform(Vector2.ZERO)
