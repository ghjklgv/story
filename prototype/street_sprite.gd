extends Node2D
## 畫面展示使用獨立四向精靈圖；序章的參數化紙娃娃另行保留。

const Art = preload("res://character_art.gd")
static var frame_cache: Dictionary = {}
static var walk_cache: Dictionary = {}
var sprite: Sprite2D
var frames: Array = []
var walk_frames: Array = []
var look: Dictionary = {}
var direction := 0
var walking := 0.0
var running := false

func _ready() -> void:
	sprite = Sprite2D.new()
	sprite.centered = false
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	add_child(sprite)

func set_role(role: String) -> void:
	if not frame_cache.has(role):
		var sheet: Texture2D = Art.texture(role, "exploration")
		var image := sheet.get_image()
		var cell := Vector2i(image.get_width() / 2, image.get_height() / 2)
		var role_frames: Array = []
		for i in range(4):
			var origin := Vector2i((i % 2) * cell.x, int(i / 2) * cell.y)
			var region := image.get_region(Rect2i(origin, cell)).get_used_rect()
			var atlas := AtlasTexture.new()
			atlas.atlas = sheet
			atlas.region = Rect2(Vector2(origin + region.position), Vector2(region.size))
			role_frames.append(atlas)
		frame_cache[role] = role_frames
	frames = frame_cache[role]
	if not walk_cache.has(role):
		var cycles: Array = []
		for facing in range(4):
			cycles.append(preload("res://walk_cycle.gd").build(frames[facing].get_image(),facing))
		walk_cache[role] = cycles
	walk_frames = walk_cache[role]
	update_sprite()

func configure(value: Dictionary, _traits: Dictionary, _gender: String, _age: int, facing := 0, stride := 0.0) -> void:
	look = value.duplicate(true)
	direction = facing
	walking = stride
	update_sprite()

func update_sprite() -> void:
	if frames.is_empty() or sprite == null:
		return
	var index := 1 + int(walking / TAU * 8.0) % 8 if walking > 0 else 0
	if running and walking > 0 and walk_frames[direction].size() >= 18: index += 9
	var texture: Texture2D = walk_frames[direction][index]
	sprite.texture = texture
	var factor := 72.0 / maxf(texture.get_height(), 1)
	sprite.scale = Vector2(factor, factor)
	sprite.offset = Vector2(-texture.get_width() / 2.0, -texture.get_height())
	sprite.position = Vector2(0, -absf(sin(walking)) * 1.2)
	queue_redraw()

func _draw() -> void:
	draw_set_transform(Vector2(0, 2), 0, Vector2(1, 0.3))
	draw_circle(Vector2.ZERO, 16, Color(0.08, 0.07, 0.04, 0.25))
	draw_set_transform(Vector2.ZERO)
