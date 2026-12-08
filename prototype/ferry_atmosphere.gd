extends RefCounted
## v0.5 氛圍層：彩繪遠景環幕、岸邊浪花、浮塵螢火、垂柳、花叢與岸石。
## 全部只加在可走範圍之外，不改變邏輯地板、碰撞或存檔。
const Art = preload("res://ferry_art.gd")
const Details = preload("res://ferry_details.gd")

## 從場景中心看向彩繪夕陽的水平方向（右上遠方）。水面閃光與遠景日暈共用。
const SUN_PAINT_DIR := Vector3(0.62, 0.0, -0.78)

static func arc_mesh(center: Vector3, radius: float, height: float, from_deg: float, to_deg: float, segments: int) -> ArrayMesh:
	var vertices := PackedVector3Array()
	var uvs := PackedVector2Array()
	for i in range(segments):
		var a := deg_to_rad(lerpf(from_deg, to_deg, float(i) / segments))
		var b := deg_to_rad(lerpf(from_deg, to_deg, float(i + 1) / segments))
		var pa := center + Vector3(cos(a), 0, sin(a)) * radius
		var pb := center + Vector3(cos(b), 0, sin(b)) * radius
		var ua := float(i) / segments
		var ub := float(i + 1) / segments
		vertices.append_array(PackedVector3Array([pa, pb, pa + Vector3.UP * height, pa + Vector3.UP * height, pb, pb + Vector3.UP * height]))
		uvs.append_array(PackedVector2Array([Vector2(ua, 0), Vector2(ub, 0), Vector2(ua, 1), Vector2(ua, 1), Vector2(ub, 0), Vector2(ub, 1)]))
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh

## 環繞水面的彩繪遠景：天空漸層、夕陽日暈、雲帶、三層山稜、對岸村落與水霧。
## 這是 HD-2D 常見的「舞台布景」手法：近處真 3D，遠處是會被景深柔化的畫布。
static func build_backdrop(s) -> void:
	var surface := ShaderMaterial.new()
	surface.shader = preload("res://hd2d_backdrop.gdshader")
	var center := Vector3(0, -0.70, -4)
	var radius := 40.0
	var from_deg := -195.0
	var to_deg := 15.0
	surface.set_shader_parameter("arc_from", deg_to_rad(from_deg))
	surface.set_shader_parameter("arc_to", deg_to_rad(to_deg))
	surface.set_shader_parameter("sun_azimuth", atan2(SUN_PAINT_DIR.z, SUN_PAINT_DIR.x))
	var node: MeshInstance3D = s.mesh_node(arc_mesh(center, radius, 16.0, from_deg, to_deg, 96), Vector3.ZERO, surface)
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	s.backdrop = node

## 沿著石岸的白色碎浪；寬度向水面外推，UV.y = 距離岸壁。
static func build_shore_foam(s, bank: PackedVector2Array) -> void:
	var vertices := PackedVector3Array()
	var uvs := PackedVector2Array()
	var run := 0.0
	for i in range(1, 7):
		var a: Vector3 = s.logical_to_world(bank[i])
		var b: Vector3 = s.logical_to_world(bank[i + 1])
		var along := (b - a).normalized()
		var out := Vector3(along.z, 0, -along.x)
		if out.z > 0: out = -out
		var width := 1.1
		var y := -0.60
		var length := a.distance_to(b)
		var pa := a + Vector3(0, y, 0)
		var pb := b + Vector3(0, y, 0)
		vertices.append_array(PackedVector3Array([pa, pb, pa + out * width, pa + out * width, pb, pb + out * width]))
		uvs.append_array(PackedVector2Array([Vector2(run, 0), Vector2(run + length, 0), Vector2(run, 1), Vector2(run, 1), Vector2(run + length, 0), Vector2(run + length, 1)]))
		run += length
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	var surface := ShaderMaterial.new()
	surface.shader = preload("res://hd2d_foam.gdshader")
	s.foam_material = surface
	var node: MeshInstance3D = s.mesh_node(mesh, Vector3.ZERO, surface)
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

static func glow_material(color: Color, energy: float) -> ShaderMaterial:
	var surface := ShaderMaterial.new()
	surface.shader = preload("res://hd2d_mote.gdshader")
	surface.set_shader_parameter("tint", color)
	surface.set_shader_parameter("energy", energy)
	return surface

static func fade_ramp() -> Gradient:
	var ramp := Gradient.new()
	ramp.set_color(0, Color(1, 1, 1, 0))
	ramp.set_color(1, Color(1, 1, 1, 0))
	ramp.add_point(0.2, Color(1, 1, 1, 1))
	ramp.add_point(0.8, Color(1, 1, 1, 1))
	return ramp

static func particles(s, at: Vector3, extents: Vector3, amount: int, lifetime: float, size: float, color: Color, energy: float, drift: Vector3, wander: float) -> CPUParticles3D:
	var emitter := CPUParticles3D.new()
	emitter.position = at
	emitter.amount = amount
	emitter.lifetime = lifetime
	emitter.preprocess = lifetime
	emitter.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	emitter.emission_box_extents = extents
	emitter.direction = Vector3(0, 1, 0)
	emitter.spread = 180
	emitter.gravity = drift
	emitter.initial_velocity_min = wander * 0.3
	emitter.initial_velocity_max = wander
	emitter.scale_amount_min = size * 0.6
	emitter.scale_amount_max = size
	emitter.color_ramp = fade_ramp()
	emitter.local_coords = false
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE
	quad.material = glow_material(color, energy)
	emitter.mesh = quad
	emitter.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	s.world.add_child(emitter)
	s.emitters.append(emitter)
	return emitter

static func build_particles(s) -> void:
	# 夕照中的浮塵：大範圍、慢、暖金色。
	particles(s, Vector3(0, 2.2, -1.5), Vector3(17, 2.0, 8), 110, 9.0, 0.07, Color("ffd49a"), 2.2, Vector3(0.05, 0.03, 0), 0.12)
	# 茶舍燈下的飛蛾光點。
	var house: Vector3 = s.house_root.position
	particles(s, house + Vector3(0, 2.3, 2.4), Vector3(3.2, 0.8, 0.9), 26, 4.0, 0.06, Color("ffc27a"), 3.0, Vector3(0, 0.05, 0), 0.35)
	# 岸邊螢火：貼近水草，偏黃綠、會閃。
	particles(s, s.logical_to_world(Vector2(640, 705)) + Vector3(0, 0.8, 0.6), Vector3(13, 0.6, 0.9), 34, 5.5, 0.09, Color("d8f08a"), 3.2, Vector3(0, 0.02, 0), 0.25)
	particles(s, s.logical_to_world(Vector2(700, 360)) + Vector3(0, 0.6, -1.4), Vector3(6, 0.5, 1.2), 22, 5.5, 0.08, Color("d8f08a"), 3.0, Vector3(0, 0.02, 0), 0.25)

## 茶舍後方的垂柳：樹冠疊在頂端，外圈一圈朝外的柳條卡片垂到人高，
## 從屋頂後方露出、往右側披垂，取代原本的圓冠樹。
static func build_willow(s, at: Vector3, scale_value: float) -> Node3D:
	var tree := Node3D.new()
	tree.position = at
	tree.scale = Vector3.ONE * scale_value
	s.world.add_child(tree)
	var trunk := CylinderMesh.new()
	trunk.top_radius = 0.24
	trunk.bottom_radius = 0.52
	trunk.height = 5.6
	var body: MeshInstance3D = s.mesh_node(trunk, Vector3(0.3, 2.7, 0), s.dark_wood, tree)
	body.rotation.z = -0.10
	for i in range(8):
		var limb := CylinderMesh.new()
		limb.top_radius = 0.04
		limb.bottom_radius = 0.13
		limb.height = 2.0
		var angle := i * TAU / 8.0
		var node: MeshInstance3D = s.mesh_node(limb, Vector3(cos(angle) * 0.7, 5.6, sin(angle) * 0.6), s.dark_wood, tree)
		node.rotation = Vector3(sin(angle) * 1.0, 0, -cos(angle) * 1.0)
	# 樹冠：平躺略傾的柳葉叢
	for i in range(9):
		var card := QuadMesh.new()
		card.size = Vector2(3.0, 2.6)
		var surface: ShaderMaterial = Art.leaves(0)
		surface.set_shader_parameter("tint", Color("cbd590") if i % 2 else Color("a9bd7e"))
		s.leaf_cards.append(surface)
		var angle := i * 2.39996
		var ring := 0.4 + (i % 3) * 0.55
		var leaf: MeshInstance3D = s.mesh_node(card, Vector3(cos(angle) * ring, 6.2 + (i % 3) * 0.3, sin(angle) * ring * 0.8), surface, tree)
		leaf.rotation.y = angle
	# 垂條：外圈一圈朝外，下緣垂到約 1.4 公尺
	for i in range(16):
		var card := QuadMesh.new()
		card.size = Vector2(2.3, 4.4)
		var surface: ShaderMaterial = Art.leaves(1)
		surface.set_shader_parameter("tint", Color("d3dc96") if i % 3 else Color("b4c482"))
		s.leaf_cards.append(surface)
		var angle := i * TAU / 16.0 + (i % 2) * 0.12
		var ring := 2.2 + (i % 3) * 0.35
		var leaf: MeshInstance3D = s.mesh_node(card, Vector3(cos(angle) * ring, 4.1 - (i % 2) * 0.35, sin(angle) * ring * 0.85), surface, tree)
		leaf.rotation.y = PI / 2.0 - angle
	return tree

## 茶舍旁的粉花樹（呼應原手繪圖左側的花枝）。
static func build_blossom_tree(s, at: Vector3, scale_value: float) -> void:
	var tree := Node3D.new()
	tree.position = at
	tree.scale = Vector3.ONE * scale_value
	s.world.add_child(tree)
	var trunk := CylinderMesh.new()
	trunk.top_radius = 0.12
	trunk.bottom_radius = 0.24
	trunk.height = 3.0
	var body: MeshInstance3D = s.mesh_node(trunk, Vector3(0, 1.5, 0), s.dark_wood, tree)
	body.rotation.z = 0.15
	for i in range(9):
		var card := QuadMesh.new()
		card.size = Vector2(2.2, 1.9)
		var surface: ShaderMaterial = Art.leaves(2)
		surface.set_shader_parameter("blossom", 1.0)
		surface.set_shader_parameter("blossom_density", 0.55)
		surface.set_shader_parameter("tint", Color("d9c9a8"))
		s.leaf_cards.append(surface)
		var angle := i * 2.39996
		var leaf: MeshInstance3D = s.mesh_node(card, Vector3(cos(angle) * 0.7 - 0.25, 3.0 + (i % 3) * 0.4, sin(angle) * 0.55), surface, tree)
		leaf.rotation.y = angle

## 斜陽光束：加法混色的漸層卡片，從右上斜落；相容渲染沒有體積霧時也有光束。
static func build_light_shafts(s) -> void:
	var surface := ShaderMaterial.new()
	surface.shader = preload("res://hd2d_shaft.gdshader")
	s.shaft_material = surface
	var spots := [Vector2(300, 470), Vector2(560, 450), Vector2(760, 520), Vector2(980, 560), Vector2(180, 600)]
	for i in range(spots.size()):
		var quad := QuadMesh.new()
		quad.size = Vector2(1.3 + (i % 3) * 0.6, 11.0)
		var at: Vector3 = s.logical_to_world(spots[i])
		var node: MeshInstance3D = s.mesh_node(quad, at + Vector3(2.2, 4.6, -1.6), surface)
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		node.rotation = Vector3(0.30, -0.55, -0.42)
		node.set_instance_shader_parameter("seed", float(i) * 1.37)

## 花叢：沿用灌木卡，以 shader 在亮部長出粉白花簇。
static func build_blossoms(s, points: Array) -> void:
	for i in range(points.size()):
		var at: Vector3 = s.logical_to_world(points[i])
		for j in range(3):
			var card := QuadMesh.new()
			card.size = Vector2(1.9, 1.7)
			var surface: ShaderMaterial = Art.leaves(2)
			surface.set_shader_parameter("blossom", 1.0)
			surface.set_shader_parameter("tint", Color("d7d8a6"))
			s.leaf_cards.append(surface)
			var node: MeshInstance3D = s.mesh_node(card, at + Vector3((j - 1) * 0.45, 0.78, (j % 2) * 0.3), surface)
			node.rotation.y = -0.5 + j * 0.55

## 碼頭左側、半沒入水中的岸石，打破石岸的直線。
static func build_shore_rocks(s) -> void:
	var stone: Material = Art.surface(0, Color("9a9a90"), 0.7)
	var points := [Vector2(470, 228), Vector2(540, 285), Vector2(610, 318), Vector2(668, 335), Vector2(735, 360), Vector2(790, 382), Vector2(1150, 470), Vector2(1240, 482)]
	for i in range(points.size()):
		var at: Vector3 = s.logical_to_world(points[i])
		var size := 0.55 + (i % 3) * 0.22
		var rock: MeshInstance3D = s.sphere(at + Vector3(0, -0.55, -0.55), size, stone)
		rock.scale = Vector3(1.3, 0.75, 1.0)
		rock.rotation.y = i * 1.1

## 水榭：立在水中石台上的六角亭，照原手繪圖補上遠處的建築層次。
static func build_water_pavilion(s, at: Vector3) -> void:
	var root := Node3D.new()
	root.position = at + Vector3(0, -0.65, 0)
	s.world.add_child(root)
	var stone: Material = Art.surface(0, Color("a7a49a"), 0.6)
	var base := CylinderMesh.new()
	base.top_radius = 2.3
	base.bottom_radius = 2.5
	base.height = 1.4
	base.radial_segments = 6
	s.mesh_node(base, Vector3(0, 0.5, 0), stone, root)
	var lacquer: Material = s.material("7a2f26", 0.6)
	for i in range(6):
		var a := i * TAU / 6.0
		var post := CylinderMesh.new()
		post.top_radius = 0.09
		post.bottom_radius = 0.10
		post.height = 2.6
		post.radial_segments = 8
		s.mesh_node(post, Vector3(cos(a) * 1.85, 2.5, sin(a) * 1.85), lacquer, root)
		var b := a + TAU / 6.0
		var mid := (Vector3(cos(a), 0, sin(a)) + Vector3(cos(b), 0, sin(b))) * 0.5 * 1.85
		var rail: MeshInstance3D = s.box(mid + Vector3(0, 1.65, 0), Vector3(1.8, 0.08, 0.08), s.dark_wood, root)
		rail.rotation.y = -(a + b) * 0.5 + PI / 2.0
	# 兩層攢尖頂，簷角上翹
	for layer in range(2):
		var roof_mesh := CylinderMesh.new()
		roof_mesh.top_radius = 0.15 if layer == 1 else 1.3
		roof_mesh.bottom_radius = 2.75 - layer * 0.75
		roof_mesh.height = 1.0 - layer * 0.1
		roof_mesh.radial_segments = 6
		var cover: MeshInstance3D = s.mesh_node(roof_mesh, Vector3(0, 4.15 + layer * 0.95, 0), s.tile, root)
		cover.rotation.y = PI / 6.0
		var rim := CylinderMesh.new()
		rim.top_radius = 2.8 - layer * 0.75
		rim.bottom_radius = 2.85 - layer * 0.75
		rim.height = 0.12
		rim.radial_segments = 6
		var edge: MeshInstance3D = s.mesh_node(rim, Vector3(0, 3.62 + layer * 0.95, 0), s.dark_wood, root)
		edge.rotation.y = PI / 6.0
	s.sphere(Vector3(0, 5.85, 0), 0.16, s.tile, root)
	s.lantern(root, Vector3(0, 3.35, 0))

## 廣場收邊：茶舍左前方的石砌花台、畫面下緣的貨堆與麻袋，把空地框起來。
static func build_plaza_dressing(s) -> void:
	var stone: Material = Art.surface(0, Color("b0a898"), 0.6)
	for spot in [Vector2(115, 452), Vector2(70, 540)]:
		var at: Vector3 = s.logical_to_world(spot)
		var planter: MeshInstance3D = s.box(at + Vector3(0, 0.28, 0), Vector3(2.4, 0.56, 1.1), stone)
		planter.rotation.y = 0.5
		for j in range(4):
			var card := QuadMesh.new()
			card.size = Vector2(1.1, 0.95)
			var surface: ShaderMaterial = Art.leaves(2)
			surface.set_shader_parameter("blossom", 1.0)
			surface.set_shader_parameter("blossom_density", 0.5 if j % 2 else 0.62)
			surface.set_shader_parameter("tint", Color("d9cfa6"))
			s.leaf_cards.append(surface)
			var leaf: MeshInstance3D = s.mesh_node(card, at + Vector3((j - 1.5) * 0.5, 0.95, (j % 2) * 0.2 - 0.1), surface)
			leaf.rotation.y = 0.5 + (j % 2) * 0.4
	var sack: Material = Art.surface(3, Color("c1aa82"), 1.0)
	for spot in [Vector2(1000, 722), Vector2(150, 735)]:
		var at: Vector3 = s.logical_to_world(spot)
		for i in range(3):
			var crate: MeshInstance3D = s.box(at + Vector3((i % 2) * 1.05, 0.48 + int(i / 2) * 0.92, (i % 2) * 0.2), Vector3(1.0, 0.92, 0.9), s.wood)
			crate.rotation.y = 0.12 * i
		for i in range(5):
			var bag: MeshInstance3D = s.sphere(at + Vector3(2.0 + (i % 3) * 0.42, 0.32 + int(i / 3) * 0.36, (i % 2) * 0.3), 0.38, sack)
			bag.scale = Vector3(1, 0.8, 0.72)
		Details.rope_coil(s, at + Vector3(-0.9, 0, 0.6))

## 精緻化細節層：石縫小草、花樹下的落花、門簾、盆栽、簷下燈串、茶舍台階石邊。
## 都是很小、不擋路的裝飾，讓大平面有可讀的細節。
static func build_fine_details(s) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 20261205
	# 石縫小草：避開主要動線中心，集中在牆腳、欄杆邊與廣場外緣。
	for i in range(90):
		var p := Vector2(rng.randf_range(70, 1210), rng.randf_range(390, 700))
		var center := Vector2(640, 520)
		if p.distance_to(center) < 260 and rng.randf() < 0.8: continue
		var card := QuadMesh.new()
		var size := rng.randf_range(0.22, 0.42)
		card.size = Vector2(size * 1.3, size)
		var surface: ShaderMaterial = Art.leaves(3 if i % 2 else 2)
		surface.set_shader_parameter("tint", Color("c9cf8f"))
		s.leaf_cards.append(surface)
		var node: MeshInstance3D = s.mesh_node(card, s.logical_to_world(p) + Vector3(0, size * 0.45, 0), surface)
		node.rotation.y = rng.randf_range(-0.6, 0.6)
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# 落花：花樹與花台周圍的粉白小花瓣。
	var petal := StandardMaterial3D.new()
	petal.albedo_color = Color("f2c4cd")
	petal.roughness = 1.0
	var petal2 := StandardMaterial3D.new()
	petal2.albedo_color = Color("fbe6e8")
	petal2.roughness = 1.0
	for spot in [Vector2(175, 430), Vector2(115, 470), Vector2(90, 545), Vector2(230, 470)]:
		for i in range(26):
			var at: Vector3 = s.logical_to_world(spot + Vector2(rng.randf_range(-70, 70), rng.randf_range(-30, 40)))
			var leaf := PlaneMesh.new()
			leaf.size = Vector2(0.07, 0.05)
			var node: MeshInstance3D = s.mesh_node(leaf, at + Vector3(0, 0.012, 0), petal if i % 3 else petal2)
			node.rotation.y = rng.randf() * TAU
			node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var house: Node3D = s.house_root
	# 門簾：米白布幔分三片，下緣微微錯開。
	var cloth := StandardMaterial3D.new()
	cloth.albedo_color = Color("eadfc6")
	cloth.roughness = 1.0
	cloth.cull_mode = BaseMaterial3D.CULL_DISABLED
	for i in range(3):
		s.box(Vector3(-0.34 + i * 0.34, 1.62 - (i % 2) * 0.06, 1.42), Vector3(0.31, 1.2 - (i % 2) * 0.12, 0.02), cloth, house)
	# 台階兩側盆栽
	var clay: Material = s.material("8a5a3c", 0.8)
	for x in [-1.45, 1.45]:
		Details.cylinder(s, Vector3(x, 0.05 + 0.22, 2.75), 0.24, 0.44, clay, house)
		for j in range(2):
			var card := QuadMesh.new()
			card.size = Vector2(0.75, 0.7)
			var surface: ShaderMaterial = Art.leaves(2)
			surface.set_shader_parameter("blossom", 1.0)
			surface.set_shader_parameter("blossom_density", 0.6)
			s.leaf_cards.append(surface)
			var node: MeshInstance3D = s.mesh_node(card, Vector3(x, 0.75, 2.75), surface, house)
			node.rotation.y = j * 1.4 + 0.3
	# 簷下燈串：二樓陽台下緣一串小紅燈籠（在招牌上方，不遮字）（只發光、不打燈，避免過多光源）。
	var red := StandardMaterial3D.new()
	red.albedo_color = Color("c2402e")
	red.emission_enabled = true
	red.emission = Color("ff6a3c")
	red.emission_energy_multiplier = 1.1
	for i in range(9):
		var x := -3.0 + i * 0.75
		var sag := sin(float(i) / 8.0 * PI) * 0.18
		var ball: MeshInstance3D = s.sphere(Vector3(x, 3.42 - sag, 2.45), 0.11, red, house)
		ball.scale = Vector3(1, 1.25, 1)
		ball.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# 台階石邊與門檻
	var curb: Material = Art.surface(0, Color("b9b1a2"), 0.6)
	s.box(Vector3(0, 0.32, 1.48), Vector3(1.3, 0.12, 0.22), s.dark_wood, house)
	for side in [-1.0, 1.0]:
		s.box(Vector3(side * 1.3, -0.05, 2.6), Vector3(0.2, 0.75, 1.7), curb, house)
