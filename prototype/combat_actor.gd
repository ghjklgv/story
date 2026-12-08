extends Node2D
## 六個手繪姿態 + 細分網格體積演出，並非真正 3D 模型或骨骼拆件。
const Art = preload("res://character_art.gd")
const POSES := ["idle", "attack", "defend", "damage", "cast", "dead"]
const VolumeShader = preload("res://combat_volume.gdshader")
var sprite := MeshInstance2D.new()
var volume_material := ShaderMaterial.new()
var meshes: Array[ArrayMesh] = []
var frames: Array[Texture2D] = []
var pose := "idle"
var role := "player"
var factor := 1.0
var clock := 0.0
var pseudo3d := true
var lean := 0.0
var light_sweep := 0.0
var grounding := 1.0

func _ready() -> void:
	volume_material.shader = VolumeShader
	sprite.material = volume_material
	add_child(sprite)

func configure(id: String) -> void:
	role = id
	var sheet := Art.texture(role, "combat")
	var source := sheet.get_image()
	var cell := Vector2i(source.get_width() / 2, source.get_height() / 3)
	for i in range(6):
		var origin := Vector2i((i % 2) * cell.x, int(i / 2) * cell.y)
		var used := source.get_region(Rect2i(origin, cell)).get_used_rect()
		var atlas := AtlasTexture.new()
		atlas.atlas = sheet
		atlas.region = Rect2(Vector2(origin + used.position), Vector2(used.size))
		frames.append(atlas)
		meshes.append(make_mesh(atlas))
	factor = 365.0 / maxf(frames[0].get_height(), 1)
	# Both source sheets face right. Opponent is mirrored to face the player.
	scale.x = -1 if role == "blade" else 1
	set_pose("idle")

func set_pose(value: String) -> void:
	if value not in POSES: return
	pose = value
	if frames.is_empty():
		return
	var frame: Texture2D = frames[POSES.find(value)]
	var atlas: AtlasTexture = frame
	sprite.texture = atlas.atlas
	sprite.mesh = meshes[POSES.find(value)]
	sprite.scale = Vector2.ONE * factor
	sprite.position = Vector2.ZERO
	volume_material.set_shader_parameter("atlas_rect", Vector4(atlas.region.position.x / atlas.atlas.get_width(), atlas.region.position.y / atlas.atlas.get_height(), atlas.region.size.x / atlas.atlas.get_width(), atlas.region.size.y / atlas.atlas.get_height()))
	update_volume()
	queue_redraw()

func _process(delta: float) -> void:
	clock += delta
	update_volume()
	queue_redraw()

func update_volume() -> void:
	volume_material.set_shader_parameter("anim_time", clock)
	volume_material.set_shader_parameter("enabled_amount", 1.0 if pseudo3d else 0.0)
	volume_material.set_shader_parameter("idle_amount", 1.0 if pose == "idle" else 0.2)
	volume_material.set_shader_parameter("lean", lean)
	volume_material.set_shader_parameter("light_sweep", light_sweep)

func make_mesh(atlas: AtlasTexture) -> ArrayMesh:
	var vertices := PackedVector3Array()
	var uvs := PackedVector2Array()
	var indices := PackedInt32Array()
	const COLUMNS := 24
	const ROWS := 32
	for y in range(ROWS + 1):
		for x in range(COLUMNS + 1):
			var uv := Vector2(float(x) / COLUMNS, float(y) / ROWS)
			vertices.append(Vector3((uv.x - 0.5) * atlas.region.size.x, (uv.y - 1) * atlas.region.size.y, 0))
			uvs.append((atlas.region.position + uv * atlas.region.size) / atlas.atlas.get_size())
	for y in range(ROWS):
		for x in range(COLUMNS):
			var i := y * (COLUMNS + 1) + x
			indices.append_array(PackedInt32Array([i, i + 1, i + COLUMNS + 1, i + 1, i + COLUMNS + 2, i + COLUMNS + 1]))
	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	arrays[Mesh.ARRAY_INDEX] = indices
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh

func _draw() -> void:
	if not pseudo3d:
		draw_set_transform(Vector2(0, 2), 0, Vector2(1, 0.23))
		draw_circle(Vector2.ZERO, 80, Color(0.02, 0.03, 0.025, 0.35))
	else:
		# Broad soft cast shadow plus two compact contact shadows beneath the feet.
		draw_set_transform(Vector2(18, 5), -0.12, Vector2(1, 0.22))
		for i in range(12, 0, -1):
			draw_circle(Vector2.ZERO, 48 + i * 3.0, Color(0.02, 0.03, 0.025, 0.012 * grounding))
		draw_set_transform(Vector2.ZERO)
		var foot_span := frames[0].get_width() * factor * 0.36 if not frames.is_empty() else 48.0
		for foot in [-foot_span, foot_span]:
			draw_set_transform(Vector2(foot, 1), 0, Vector2(1, 0.27))
			for i in range(5, 0, -1):
				draw_circle(Vector2.ZERO, 7 + i * 3.0, Color(0.015, 0.02, 0.015, 0.04 * grounding))
	draw_set_transform(Vector2.ZERO)
