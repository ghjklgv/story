extends Node2D
## 先在 80×100 透明視埠生成角色，再以最近鄰取樣顯示。

const AvatarCanvas = preload("res://avatar_canvas.gd")
var viewport: SubViewport
var canvas: Node2D
var sprite: Sprite2D

func _ready() -> void:
	viewport = SubViewport.new()
	viewport.size = Vector2i(80, 100)
	viewport.transparent_bg = true
	viewport.disable_3d = true
	viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	viewport.canvas_item_default_texture_filter = Viewport.DEFAULT_CANVAS_ITEM_TEXTURE_FILTER_NEAREST
	add_child(viewport)
	canvas = AvatarCanvas.new()
	viewport.add_child(canvas)
	sprite = Sprite2D.new()
	sprite.texture = viewport.get_texture()
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	sprite.position = Vector2(0, -43)
	add_child(sprite)

func configure(look: Dictionary, traits: Dictionary, gender: String, age: int, facing := 0, stride := 0.0) -> void:
	canvas.look = look.duplicate(true)
	canvas.traits = traits.duplicate(true)
	canvas.gender = gender
	canvas.age = age
	canvas.facing = facing
	canvas.stride = stride
	canvas.queue_redraw()
