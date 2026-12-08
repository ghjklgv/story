extends Node3D
const Art = preload("res://character_art.gd")
var body := Sprite3D.new()
var ring := MeshInstance3D.new()
var frames: Array[Texture2D] = []
var slot_id := 0
var original_height := 2.7

func material(color: Color, emissive := false) -> StandardMaterial3D:
	var result := StandardMaterial3D.new()
	result.albedo_color = color
	result.roughness = 0.85
	if emissive:
		result.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	return result

func configure(unit: Dictionary) -> void:
	slot_id = unit.id
	var combat: bool = Art.ROLES[unit.art].has("combat")
	var sheet := Art.texture(unit.art, "combat" if combat else "portrait")
	var source := sheet.get_image()
	var cell := Vector2i(source.get_width() / 2, source.get_height() / 3) if combat else source.get_size()
	for i in range(6 if combat else 1):
		var origin := Vector2i((i % 2) * cell.x, int(i / 2) * cell.y) if combat else Vector2i.ZERO
		var bounds := source.get_region(Rect2i(origin, cell)).get_used_rect()
		var frame := AtlasTexture.new()
		frame.atlas = sheet
		frame.region = Rect2(Vector2(origin + bounds.position), Vector2(bounds.size))
		frames.append(frame)
	add_child(body)
	body.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
	body.shaded = false
	body.alpha_cut = SpriteBase3D.ALPHA_CUT_OPAQUE_PREPASS
	body.alpha_scissor_threshold = 0.25
	body.double_sided = true
	body.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	body.pixel_size = original_height / frames[0].get_height()
	body.flip_h = unit.side == 1
	var tint := [Color.WHITE, Color.WHITE, Color("b5d8be"), Color("bed2e6"), Color("d2bb9e"), Color.WHITE]
	body.modulate = tint[unit.id % 6] * (Color("f4d8ce") if unit.side == 1 else Color.WHITE)
	set_pose(0)
	var mesh := TorusMesh.new()
	mesh.inner_radius = 0.64
	mesh.outer_radius = 0.71
	mesh.rings = 28
	mesh.ring_segments = 8
	ring.mesh = mesh
	ring.scale.y = 0.15
	ring.position.y = 0.025
	ring.material_override = material(Color("7ec0a0") if unit.side == 0 else Color("c18670"), true)
	add_child(ring)
	# Elliptical contact shade remains readable when a billboard shadow turns edge-on.
	var shade := MeshInstance3D.new()
	var disc := CylinderMesh.new()
	disc.top_radius = 0.57
	disc.bottom_radius = 0.57
	disc.height = 0.008
	disc.radial_segments = 24
	shade.mesh = disc
	shade.position.y = 0.012
	var shade_material := material(Color(0.025, 0.035, 0.025, 0.30), true)
	shade_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	shade.material_override = shade_material
	add_child(shade)

func set_pose(index: int) -> void:
	if frames.is_empty(): return
	body.texture = frames[mini(index, frames.size() - 1)]
	body.offset = Vector2(0, body.texture.get_height() / 2.0)

func mark(active: bool, targeted: bool) -> void:
	ring.scale.x = 1.2 if active or targeted else 1.0
	ring.scale.z = ring.scale.x
	ring.material_override = material(Color("f2d590") if active else (Color("ed9677") if targeted else (Color("69a88e") if slot_id < 6 else Color("ae7866"))), true)
