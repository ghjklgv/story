extends Control
## 3D 表現層；邏輯座標仍由 street/world_maps 擁有，沿用 v4 存檔。
const Maps = preload("res://world_maps.gd")
const Art = preload("res://ferry_art.gd")
const Details = preload("res://ferry_details.gd")
const Atmosphere = preload("res://ferry_atmosphere.gd")
var game: Node
var viewport: SubViewport
var world := Node3D.new()
var camera := Camera3D.new()
var hero := Sprite3D.new()
var hero_frames: Array[Texture2D] = []
var hero_walk_frames: Array = []
var hero_frame_index := 0
var sun := DirectionalLight3D.new()
var rim_light := DirectionalLight3D.new()
var backdrop: MeshInstance3D
var foam_material: ShaderMaterial
var emitters: Array[CPUParticles3D] = []
var dof: CameraAttributesPractical
var shaft_material: ShaderMaterial
var walk_time := 0.0
var last_hero := Vector3.INF
var last_facing := -1
var turn_timer := 0.0
var dust: CPUParticles3D
## 部件骨架角色（Skeleton2D）；設為 false 則退回逐格步行圖。
var use_rig := true
var rig: RefCounted
var last_frame_index := 0
var water_material: ShaderMaterial
var boat: Node3D
var labels: Dictionary = {}
var lanterns: Array[OmniLight3D] = []
var terrain: MeshInstance3D
var phase := 0.0
const DEFAULT_YAW := -0.45
## v0.5 鏡頭：俯角由約 37° 降到 20°、FOV 38→30、拉遠到 30，
## 角色約佔畫面高 13%，並看得到對岸遠景（v0.4：距離 23、FOV 38、俯角約 37°）。
const DEFAULT_DISTANCE := 27.0
const PITCH_DEGREES := 20.0
const CAMERA_FOV := 30.0
const MIN_DISTANCE := 21.0
const MAX_DISTANCE := 36.0
var yaw := DEFAULT_YAW
var distance := DEFAULT_DISTANCE
var dragging := false
var focus := Vector3.ZERO
var focus_ready := false
var mesh_count := 0
var wood: ShaderMaterial
var dark_wood: ShaderMaterial
var tile: ShaderMaterial
var foliage: ShaderMaterial
var hanging_foliage: ShaderMaterial
var foreground_tree: Node3D
var house_root: Node3D
var leaf_cards: Array[ShaderMaterial] = []

func logical_to_world(point: Vector2) -> Vector3:
	return Vector3((point.x - 640.0) / 40.0, 0, (point.y - 520.0) / 28.0)

func world_to_logical(point: Vector3) -> Vector2:
	return Vector2(point.x * 40.0 + 640.0, point.z * 28.0 + 520.0)

func deck_height(point: Vector2) -> float:
	return 0.16 if point.x > 820 and point.y < 435 else 0.0

func material(color: String, roughness := 0.85) -> StandardMaterial3D:
	var result := StandardMaterial3D.new()
	result.albedo_color = Color(color)
	result.roughness = roughness
	return result

func mesh_node(mesh: Mesh, at: Vector3, surface: Material, parent: Node = null, solid := false) -> MeshInstance3D:
	if parent == null: parent = world
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.position = at
	node.material_override = surface
	parent.add_child(node)
	mesh_count += 1
	if solid:
		var body := StaticBody3D.new()
		body.collision_layer = 2
		var shape := CollisionShape3D.new()
		shape.shape = mesh.create_trimesh_shape()
		body.add_child(shape)
		node.add_child(body)
	return node

func box(at: Vector3, size: Vector3, surface: Material, parent: Node = null, solid := false) -> MeshInstance3D:
	var mesh := BoxMesh.new()
	mesh.size = size
	return mesh_node(mesh, at, surface, parent, solid)

func sphere(at: Vector3, radius: float, surface: Material, parent: Node = null) -> MeshInstance3D:
	var mesh := SphereMesh.new()
	mesh.radius = radius
	mesh.height = radius * 1.7
	mesh.radial_segments = 12
	mesh.rings = 6
	return mesh_node(mesh, at, surface, parent)

func triangles(vertices: PackedVector3Array) -> ArrayMesh:
	var normals := PackedVector3Array()
	for i in range(0, vertices.size(), 3):
		var normal := (vertices[i + 2] - vertices[i]).cross(vertices[i + 1] - vertices[i]).normalized()
		for j in range(3): normals.append(normal)
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	arrays[Mesh.ARRAY_NORMAL] = normals
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	wood = ShaderMaterial.new()
	wood.shader = preload("res://hd2d_wood.gdshader")
	wood.set_shader_parameter("wood_color",Color("8a6543"))
	var wood_texture := Art.atlas_part("materials",2)
	if wood_texture != null: wood.set_shader_parameter("wood_texture",wood_texture)
	dark_wood = ShaderMaterial.new()
	dark_wood.shader = preload("res://hd2d_wood.gdshader")
	dark_wood.set_shader_parameter("wood_color",Color("4b3828"))
	if wood_texture != null: dark_wood.set_shader_parameter("wood_texture",wood_texture)
	foliage = ShaderMaterial.new()
	foliage.shader = preload("res://hd2d_foliage.gdshader")
	hanging_foliage = foliage.duplicate()
	hanging_foliage.set_shader_parameter("hanging",true)
	tile = Art.surface(1,Color("aab6be"),0.48)
	viewport = SubViewport.new()
	viewport.size = Vector2i(1280, 800)
	viewport.own_world_3d = true
	viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	# v0.5 精緻化：4× MSAA＋FXAA，幾何邊緣不再鋸齒。
	viewport.msaa_3d = Viewport.MSAA_4X
	viewport.screen_space_aa = Viewport.SCREEN_SPACE_AA_FXAA
	add_child(viewport)
	viewport.add_child(world)
	var display := TextureRect.new()
	display.size = Vector2(1280, 800)
	display.texture = viewport.get_texture()
	display.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	display.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var finish := ShaderMaterial.new()
	finish.shader = preload("res://hd2d_finish.gdshader")
	# Forward+ 已有原生景深，畫面柔焦帶減半；相容渲染則全靠它。
	finish.set_shader_parameter("tilt_strength", 0.30 if RenderingServer.get_current_rendering_method() == "forward_plus" else 1.0)
	display.material = finish
	add_child(display)
	build_world()
	build_hero()
	for id in Maps.points_for("ferry"):
		var label := Label.new()
		label.text = {"return": "回槐下驛", "boat": "渡船", "cargo": "貨箱", "herb": "藥草籃", "water": "江畔"}[id]
		label.size = Vector2(110, 26)
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		label.add_theme_font_size_override("font_size", 15)
		label.add_theme_color_override("font_color", Color("f3e2b5"))
		label.add_theme_color_override("font_outline_color", Color("182a23"))
		label.add_theme_constant_override("outline_size", 5)
		label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(label)
		labels[id] = label
	sync(0)

func build_world() -> void:
	var env := WorldEnvironment.new()
	var settings := Environment.new()
	# v0.5 黃昏 18:00：暖金主光＋冷紫環境光，與原手繪背景的夕照一致。
	var sky := Sky.new()
	var sky_material := ShaderMaterial.new()
	sky_material.shader = preload("res://hd2d_sky.gdshader")
	sky.sky_material = sky_material
	settings.sky = sky
	settings.background_mode = Environment.BG_SKY
	settings.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	settings.ambient_light_color = Color("a8a0a0")
	settings.ambient_light_energy = 0.62
	settings.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	settings.fog_enabled = true
	settings.fog_light_color = Color("c9a790")
	settings.fog_light_energy = 0.85
	settings.fog_sun_scatter = 0.25
	settings.fog_density = 0.0007
	settings.fog_sky_affect = 0.0
	settings.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	settings.tonemap_white = 5.0
	settings.adjustment_enabled = true
	settings.adjustment_brightness = 1.03
	settings.adjustment_contrast = 1.06
	settings.adjustment_saturation = 1.06
	if RenderingServer.get_current_rendering_method() == "forward_plus":
		settings.ssao_enabled = true
		settings.ssao_radius = 1.2
		settings.ssao_intensity = 1.6
		settings.glow_enabled = true
		settings.glow_intensity = 0.55
		settings.glow_strength = 1.05
		settings.glow_bloom = 0.05
		settings.glow_hdr_threshold = 1.1
		settings.glow_blend_mode = Environment.GLOW_BLEND_MODE_SCREEN
		for level in range(7): settings.set_glow_level(level, [0.0,0.0,1.0,0.9,0.7,0.5,0.0][level])
		# 水面倒映茶舍、渡船與燈火
		settings.ssr_enabled = true
		settings.ssr_max_steps = 56
		settings.ssr_fade_in = 0.12
		settings.ssr_fade_out = 2.5
		settings.ssr_depth_tolerance = 0.4
		# 體積霧：燈籠光暈與斜陽光束
		settings.volumetric_fog_enabled = true
		settings.volumetric_fog_density = 0.0010
		settings.volumetric_fog_albedo = Color("ffe2c2")
		settings.volumetric_fog_anisotropy = 0.55
		settings.volumetric_fog_length = 40.0
		settings.volumetric_fog_ambient_inject = 0.12
		settings.volumetric_fog_sky_affect = 0.0
	env.environment = settings
	world.add_child(env)
	# 主光：右前方低角度夕照，照亮茶舍正面並把長影投向左後方。
	sun.basis = Basis.looking_at(-Vector3(0.68, 0.40, 0.58).normalized(), Vector3.UP)
	sun.light_color = Color("ffe0bc")
	sun.light_energy = 1.35
	sun.shadow_enabled = true
	sun.shadow_blur = 1.4
	sun.directional_shadow_max_distance = 80
	sun.light_volumetric_fog_energy = 0.8
	world.add_child(sun)
	# 逆光：來自彩繪夕陽的方向，替屋簷、樹梢與船篷勾一道暖邊。
	rim_light.basis = Basis.looking_at(-Vector3(0.55, 0.30, -0.78).normalized(), Vector3.UP)
	rim_light.light_color = Color("ff9f5a")
	rim_light.light_energy = 0.55
	rim_light.light_specular = 0.0
	rim_light.shadow_enabled = false
	rim_light.light_volumetric_fog_energy = 0.0
	rim_light.sky_mode = DirectionalLight3D.SKY_MODE_LIGHT_ONLY
	world.add_child(rim_light)
	var water := PlaneMesh.new()
	water.size = Vector2(180, 160)
	water_material = ShaderMaterial.new()
	water_material.shader = preload("res://hd2d_water.gdshader")
	mesh_node(water, Vector3(0, -0.65, -30), water_material)
	var polygon := Maps.floor_for("ferry")
	var indices := Geometry2D.triangulate_polygon(polygon)
	var vertices := PackedVector3Array()
	for i in range(0, indices.size(), 3):
		var a := logical_to_world(polygon[indices[i]])
		var b := logical_to_world(polygon[indices[i + 1]])
		var c := logical_to_world(polygon[indices[i + 2]])
		if (b-a).cross(c-a).y > 0:
			vertices.append_array(PackedVector3Array([a,c,b]))
		else: vertices.append_array(PackedVector3Array([a,b,c]))
	var ground := ShaderMaterial.new()
	ground.shader = preload("res://hd2d_ground.gdshader")
	var ground_texture := Art.atlas_part("materials",0)
	if ground_texture != null: ground.set_shader_parameter("stone_texture",ground_texture)
	terrain = mesh_node(triangles(vertices), Vector3.ZERO, ground)
	var floor_body := StaticBody3D.new()
	floor_body.collision_layer = 1
	var floor_shape := CollisionShape3D.new()
	floor_shape.shape = terrain.mesh.create_trimesh_shape()
	floor_body.add_child(floor_shape)
	terrain.add_child(floor_body)
	terrain.visible = false
	# The visual bank extends under the buildings; the collision floor remains
	# exactly the established playable polygon for old save compatibility.
	var bank := PackedVector2Array([Vector2(-220,180),Vector2(420,180),Vector2(500,260),Vector2(720,360),Vector2(820,400),Vector2(1000,440),Vector2(1340,490),Vector2(1700,1100),Vector2(-400,1100)])
	var bank_indices := Geometry2D.triangulate_polygon(bank)
	var bank_vertices := PackedVector3Array()
	for i in range(0,bank_indices.size(),3):
		var a := logical_to_world(bank[bank_indices[i]])
		var b := logical_to_world(bank[bank_indices[i+1]])
		var c := logical_to_world(bank[bank_indices[i+2]])
		if (b-a).cross(c-a).y > 0: bank_vertices.append_array(PackedVector3Array([a,c,b]))
		else: bank_vertices.append_array(PackedVector3Array([a,b,c]))
	mesh_node(triangles(bank_vertices),Vector3(0,-0.008,0),ground)
	# A continuous raised quay replaces the former bead-like row of stones.
	var quay_surface := Art.surface(0,Color("8296a0"),0.38)
	for i in range(1,7):
		var a := logical_to_world(bank[i])
		var b := logical_to_world(bank[i+1])
		var wall := PackedVector3Array([a,b,a-Vector3.UP*1.05,a-Vector3.UP*1.05,b,b-Vector3.UP*1.05])
		mesh_node(triangles(wall),Vector3.ZERO,quay_surface)
		var count := maxi(1,int(a.distance_to(b)/0.75))
		for j in range(count):
			var at := a.lerp(b,(float(j)+0.5)/count)
			var cap := box(at+Vector3(0,0.05,0),Vector3(a.distance_to(b)/count-0.018,0.14,0.28),quay_surface)
			cap.rotation.y = -atan2((b-a).z,(b-a).x)
	build_pier()
	build_house(logical_to_world(Vector2(350, 305)))
	build_cargo()
	build_boat()
	foreground_tree = build_tree(logical_to_world(Vector2(50, 630)), 1.05)
	Atmosphere.build_willow(self, logical_to_world(Vector2(430, 205)), 1.0)
	Atmosphere.build_blossom_tree(self, logical_to_world(Vector2(175, 398)), 1.0)
	build_tree(logical_to_world(Vector2(1110, 690)), 1.1)
	# v0.5：原本的稜柱小山改為彩繪遠景環幕＋水霧（見 ferry_atmosphere.gd）。
	Atmosphere.build_backdrop(self)
	Atmosphere.build_shore_foam(self, bank)
	Atmosphere.build_shore_rocks(self)
	# Foreground beams sit outside the walkable bounds and create real occlusion.
	# 前景石欄杆（取代粗木橫樑）：上下兩道石扶手＋寶瓶欄杆柱，碰撞量體不變。
	var balustrade := Art.surface(0,Color("c8bfae"),0.7)
	var rail := box(Vector3(0, 0.92, 7.2), Vector3(12, 0.14, 0.24), balustrade, null, true)
	rail.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	box(Vector3(0, 0.12, 7.2), Vector3(12, 0.16, 0.30), balustrade)
	for i in range(28):
		var x := -5.6 + i * (11.2 / 27.0)
		if absf(fmod(x + 5.7, 1.9)) < 0.2: continue
		var post := CylinderMesh.new()
		post.top_radius = 0.045
		post.bottom_radius = 0.07
		post.height = 0.68
		post.radial_segments = 8
		mesh_node(post, Vector3(x, 0.52, 7.2), balustrade)
	for x in [-5.7, 5.7]: box(Vector3(x, 0.55, 7.2), Vector3(0.24, 1.1, 0.24), balustrade, null, true)
	Details.decorate(self)
	Atmosphere.build_blossoms(self, [Vector2(190, 412), Vector2(35, 470), Vector2(1240, 525)])
	Atmosphere.build_particles(self)
	Atmosphere.build_light_shafts(self)
	Atmosphere.build_water_pavilion(self, logical_to_world(Vector2(720, 250)))
	Atmosphere.build_plaza_dressing(self)
	Atmosphere.build_fine_details(self)
	world.add_child(camera)
	camera.current = true
	camera.fov = CAMERA_FOV
	camera.near = 0.1
	camera.far = 200
	if RenderingServer.get_current_rendering_method() == "forward_plus":
		# 移軸景深：焦點鎖在角色，遠近兩端依鏡頭距離即時更新（見 update_focus）。
		dof = CameraAttributesPractical.new()
		dof.dof_blur_far_enabled = true
		dof.dof_blur_near_enabled = true
		dof.dof_blur_amount = 0.07
		camera.attributes = dof

func build_pier() -> void:
	var start := logical_to_world(Vector2(865, 415))
	var end := logical_to_world(Vector2(1050, 295))
	var center := (start + end) * 0.5
	var length := start.distance_to(end)
	var pier := Node3D.new()
	pier.position = center
	pier.rotation.y = atan2((end-start).x, (end-start).z)
	world.add_child(pier)
	for i in range(26):
		box(Vector3(0, 0.08, -length/2 + (i+0.5)*length/26), Vector3(2.7, 0.16, length/26-0.025), wood, pier)
	for z in [-length/2, 0.0, length/2]:
		for x in [-1.52, 1.52]:
			box(Vector3(x, 0.32, z), Vector3(0.23, 1.1, 0.23), dark_wood, pier, true)
			box(Vector3(x, 0.90, z), Vector3(0.36, 0.12, 0.36), wood, pier)

func roof(parent: Node, width: float, depth: float, at_y: float) -> void:
	var vertices := PackedVector3Array()
	for i in range(20):
		var z1 := -depth/2 + depth * i/20
		var z2 := -depth/2 + depth * (i+1)/20
		var y1 := at_y + pow(1-absf(z1)/(depth/2), 0.8) * 1.35 + pow(absf(z1)/(depth/2), 8) * 0.20
		var y2 := at_y + pow(1-absf(z2)/(depth/2), 0.8) * 1.35 + pow(absf(z2)/(depth/2), 8) * 0.20
		vertices.append_array(PackedVector3Array([Vector3(-width/2,y1,z1),Vector3(-width/2,y2,z2),Vector3(width/2,y1,z1),Vector3(width/2,y1,z1),Vector3(-width/2,y2,z2),Vector3(width/2,y2,z2)]))
		box(Vector3(0,y1+0.04,z1), Vector3(width+0.08,0.07,0.09), tile, parent)
	var cover := mesh_node(triangles(vertices), Vector3.ZERO, tile, parent, true)
	cover.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_DOUBLE_SIDED
	box(Vector3(0,at_y+1.43,0), Vector3(width+0.45,0.15,0.16), tile, parent)
	eave_tips(parent, width, depth, at_y+0.20)

## 翹角：四個屋角各加一段上揚的脊端。
func eave_tips(parent: Node, width: float, depth: float, at_y: float) -> void:
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			var tip := box(Vector3(sx*(width/2+0.05), at_y+0.08, sz*(depth/2-0.05)), Vector3(0.55,0.16,0.26), tile, parent)
			tip.rotation.z = sx*0.38
			var cap := box(Vector3(sx*(width/2+0.30), at_y+0.22, sz*(depth/2-0.05)), Vector3(0.22,0.20,0.30), tile, parent)
			cap.rotation.z = sx*0.38

## 一樓腰簷：前後兩片斜瓦，讓兩層樓的立面有層次。
func skirt_roof(parent: Node, width: float, inner_z: float, outer_z: float, top_y: float, bottom_y: float) -> void:
	for side in [-1.0, 1.0]:
		var a := Vector3(-width/2, top_y, side*inner_z)
		var b := Vector3(width/2, top_y, side*inner_z)
		var c := Vector3(-width/2, bottom_y, side*outer_z)
		var d := Vector3(width/2, bottom_y, side*outer_z)
		var plane := mesh_node(triangles(PackedVector3Array([a,c,b,b,c,d] if side > 0 else [a,b,c,b,d,c])), Vector3.ZERO, tile, parent)
		plane.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_DOUBLE_SIDED
		for i in range(6):
			var t := (i+0.5)/6.0
			box(Vector3(0, lerpf(top_y,bottom_y,t)+0.04, side*lerpf(inner_z,outer_z,t)), Vector3(width+0.06,0.06,0.08), tile, parent)
		box(Vector3(0,bottom_y-0.02,side*outer_z), Vector3(width+0.2,0.10,0.12), dark_wood, parent)
	eave_tips(parent, width, outer_z*2.0, bottom_y-0.1)

func build_house(at: Vector3) -> void:
	var house := Node3D.new()
	house_root = house
	house.position = at
	house.position.y = 0.38
	world.add_child(house)
	box(Vector3(0,0.06,0), Vector3(6.5,0.75,3.8), Art.surface(0,Color("7d8991"),0.45), house, true)
	box(Vector3(0,1.65,0), Vector3(5.6,2.8,2.6), Art.surface(3,Color("d9d2bc"),0.45), house, true)
	for x in [-2.7, 2.7]:
		for z in [-1.25,1.25]: box(Vector3(x,1.7,z),Vector3(0.21,3.1,0.21),dark_wood,house)
	box(Vector3(0,1.4,1.33), Vector3(1.05,2.1,0.12), dark_wood, house)
	var glow := material("f4b961")
	glow.emission_enabled = true
	glow.emission = Color("ffb958")
	glow.emission_energy_multiplier = 1.5
	for x in [-1.7,1.7]:
		box(Vector3(x,1.75,1.34), Vector3(1.0,1.05,0.10), glow,house)
		for j in range(5): box(Vector3(x-0.46+j*0.23,1.75,1.42),Vector3(0.045,1.1,0.06),dark_wood,house)
		for y in [1.3,1.65,2.0,2.3]: box(Vector3(x,y,1.43),Vector3(1.05,0.045,0.06),dark_wood,house)
	for i in range(3): box(Vector3(0,0.10+i*0.09,1.9-i*0.21),Vector3(2.2,0.16,0.45),material("8e8a73"),house)
	# v0.5 第三輪：加蓋二樓（白灰牆、窗格、陽台欄杆、簷下燈籠），一樓改為腰簷。
	skirt_roof(house,7.0,1.25,2.38,3.62,3.12)
	box(Vector3(0,4.45,-0.1), Vector3(5.0,2.3,2.3), Art.surface(3,Color("ddd5bf"),0.45), house, true)
	for x in [-2.45,2.45]:
		for z in [-1.2,1.0]: box(Vector3(x,4.45,z),Vector3(0.18,2.35,0.18),dark_wood,house)
	for y in [3.38,5.52]: box(Vector3(0,y,1.06),Vector3(5.1,0.12,0.12),dark_wood,house)
	var upper_glow := material("e8b46a")
	upper_glow.emission_enabled = true
	upper_glow.emission = Color("ffb958")
	upper_glow.emission_energy_multiplier = 0.45
	for x in [-1.35,1.35]:
		box(Vector3(x,4.5,1.07),Vector3(1.4,1.0,0.08),upper_glow,house)
		for j in range(6): box(Vector3(x-0.6+j*0.24,4.5,1.13),Vector3(0.04,1.05,0.05),dark_wood,house)
		for y in [4.1,4.5,4.9]: box(Vector3(x,y,1.13),Vector3(1.45,0.04,0.05),dark_wood,house)
	box(Vector3(0,3.62,1.72), Vector3(5.4,0.10,1.25), dark_wood, house)
	for y in [3.98,4.18]: box(Vector3(0,y,2.32),Vector3(5.4,0.07,0.07),wood,house)
	for j in range(19): box(Vector3(-2.7+j*0.3,3.9,2.32),Vector3(0.05,0.5,0.05),dark_wood,house)
	roof(house,6.6,4.0,5.55)
	for x in [-1.9,1.9]: lantern(house,Vector3(x,5.15,1.95))
	# v0.5：招牌前移到椽頭之外（z 1.42→2.36），避免高角度時被 17 根椽木切碎、看起來像鏡像字。
	box(Vector3(0,2.78,2.36),Vector3(2.35,0.54,0.12),dark_wood,house)
	var sign := Label3D.new()
	sign.text = "河畔茶舍"
	sign.font = game.font
	sign.font_size = 64
	sign.pixel_size = 0.007
	sign.modulate = Color("e1c789")
	sign.outline_size = 0
	sign.double_sided = false
	sign.position = Vector3(0,2.78,2.43)
	house.add_child(sign)
	for x in [-2.3,2.3]: lantern(house,Vector3(x,2.25,1.75))

func lantern(parent: Node, at: Vector3) -> void:
	var surface := material("d99343")
	surface.emission_enabled = true
	surface.emission = Color("e9a34b")
	sphere(at,0.26,surface,parent)
	box(at+Vector3(0,0.28,0),Vector3(0.35,0.10,0.35),dark_wood,parent)
	var light := OmniLight3D.new()
	light.position = at
	light.light_color = Color("ffbd6c")
	light.light_energy = 1.1
	light.omni_range = 8
	light.light_volumetric_fog_energy = 2.2
	parent.add_child(light)
	lanterns.append(light)

func build_cargo() -> void:
	var at := logical_to_world(Vector2(580, 355))
	for i in range(4):
		var center := at + Vector3((i%2)*1.15,0.55+int(i/2)*0.9,(i%2)*0.25)
		box(center,Vector3(1.08,1.0,0.95),wood,null,true)
		for y in [-0.38,0.38]: box(center+Vector3(0,y,0.50),Vector3(1.12,0.09,0.07),dark_wood)
		for x in [-0.45,0.45]: box(center+Vector3(x,0,0.50),Vector3(0.09,1.05,0.07),dark_wood)
	var basket := CylinderMesh.new()
	basket.top_radius = 0.35
	basket.bottom_radius = 0.27
	basket.height = 0.28
	mesh_node(basket,logical_to_world(Vector2(400,515))+Vector3(0,0.14,0),wood)
	for i in range(2):
		var herbs := QuadMesh.new()
		herbs.size = Vector2(0.65,0.55)
		var surface := Art.leaves(2)
		leaf_cards.append(surface)
		var plant := mesh_node(herbs,logical_to_world(Vector2(400,515))+Vector3(0,0.39,0),surface)
		plant.rotation.y = i*1.3

func build_tree(at: Vector3, scale_value: float) -> Node3D:
	var tree := Node3D.new()
	tree.position = at
	tree.scale = Vector3.ONE * scale_value
	world.add_child(tree)
	var trunk := CylinderMesh.new()
	trunk.top_radius = 0.16
	trunk.bottom_radius = 0.30
	trunk.height = 3.8
	mesh_node(trunk,Vector3(0,1.9,0),dark_wood,tree)
	for i in range(6):
		var branch := CylinderMesh.new()
		branch.top_radius = 0.045
		branch.bottom_radius = 0.11
		branch.height = 1.8
		var limb := mesh_node(branch,Vector3(sin(i*2.4)*0.5,2.8,cos(i*2.4)*0.45),dark_wood,tree)
		limb.rotation.z = sin(i*2.4)*0.65
		limb.rotation.x = cos(i*2.4)*0.55
	for i in range(5):
		var crown := QuadMesh.new()
		crown.size = Vector2(3.8,3.4)
		var surface := Art.leaves(i%2)
		leaf_cards.append(surface)
		var leaf := mesh_node(crown,Vector3(sin(i*2.4)*0.65,3.2+(i%2)*0.45,cos(i*2.4)*0.55),surface,tree)
		leaf.rotation.y = (i-2)*0.4
	return tree

func build_boat() -> void:
	Details.make_boat(self)

func build_hero() -> void:
	var rig_images: Array = []
	for direction in range(game.player_actor.frames.size()):
		var atlas: Texture2D = game.player_actor.frames[direction]
		var image: Image = atlas.get_image()
		image.convert(Image.FORMAT_RGBA8)
		image.resize(maxi(1,int(image.get_width()*96.0/image.get_height())),96,Image.INTERPOLATE_NEAREST)
		for y in range(image.get_height()):
			for x in range(image.get_width()):
				var color := image.get_pixel(x,y)
				color.a = 1.0 if color.a > 0.3 else 0.0
				image.set_pixel(x,y,color)
		var cycle := preload("res://walk_cycle.gd").build(image,direction)
		var trimmed: Image = preload("res://walk_cycle.gd").trim(atlas.get_image())
		trimmed.resize(maxi(1,roundi(trimmed.get_width()*96.0/trimmed.get_height())),96,Image.INTERPOLATE_NEAREST)
		for y in range(trimmed.get_height()):
			for x in range(trimmed.get_width()):
				var px := trimmed.get_pixel(x,y)
				px.a = 1.0 if px.a > 0.3 else 0.0
				trimmed.set_pixel(x,y,px)
		add_rim(trimmed)
		rig_images.append(trimmed)
		var lit: Array[Texture2D] = []
		for frame in cycle:
			var pixels := frame.get_image()
			add_rim(pixels)
			lit.append(ImageTexture.create_from_image(pixels))
		hero_frames.append(lit[0])
		hero_walk_frames.append(lit)
	if use_rig:
		rig = preload("res://cutout_rig.gd").new()
		rig.setup(rig_images, self)
	hero.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
	hero.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	hero.shaded = false
	hero.modulate = Color(1.0, 0.95, 0.88)
	hero.double_sided = true
	hero.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
	hero.alpha_scissor_threshold = 0.3
	hero.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	world.add_child(hero)
	var disc := CylinderMesh.new()
	disc.top_radius = 0.32
	disc.bottom_radius = 0.32
	disc.height = 0.008
	var shade := material("33423b")
	shade.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	shade.albedo_color.a = 0.3
	var contact := mesh_node(disc,Vector3.ZERO,shade,hero)
	contact.position.y = 0.01

## 夕照邊光：主光來自右前上方，於右緣與上緣的外側像素各提亮一格。
func add_rim(image: Image) -> void:
	var source: Image = image.duplicate()
	var warm := Color(1.0, 0.84, 0.58)
	for y in range(image.get_height()):
		for x in range(image.get_width()):
			var color: Color = source.get_pixel(x,y)
			if color.a < 0.5: continue
			var right: bool = x + 1 >= image.get_width() or source.get_pixel(x+1,y).a < 0.5
			var top: bool = y == 0 or source.get_pixel(x,y-1).a < 0.5
			if right or top:
				image.set_pixel(x,y,color.lerp(warm,0.55 if right else 0.35))

func set_active(value: bool) -> void:
	if visible == value: return
	if value and not visible: focus_ready = false
	visible = value
	set_process(value)
	viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS if value else SubViewport.UPDATE_DISABLED
	if value: sync(0)

func projected(point: Vector2) -> Vector2:
	var at := logical_to_world(point)
	at.y = deck_height(point)
	return camera.unproject_position(at) * Vector2(1280.0/viewport.size.x,800.0/viewport.size.y)

func ground_at(screen_point: Vector2) -> Variant:
	var point := screen_point * Vector2(float(viewport.size.x)/1280,float(viewport.size.y)/800)
	var origin := camera.project_ray_origin(point)
	var direction := camera.project_ray_normal(point)
	var hit: Variant = Plane(Vector3.UP,0).intersects_ray(origin,direction)
	if hit == null: return null
	var logical := world_to_logical(hit)
	var height := deck_height(logical)
	if height > 0:
		var raised: Variant = Plane(Vector3.UP,height).intersects_ray(origin,direction)
		if raised != null and deck_height(world_to_logical(raised)) > 0: return world_to_logical(raised)
	return logical

func pick(screen_point: Vector2, run := false) -> void:
	if game.mode != "world" or screen_point.y < 80 or screen_point.y > 699: return
	for id in game.points:
		var at := projected(game.points[id])
		if Rect2(at-Vector2(48,60),Vector2(96,85)).has_point(screen_point):
			game.set_destination(game.points[id],id,run)
			return
	var point: Variant = ground_at(screen_point)
	if point is Vector2 and game.walkable(point): game.set_destination(point,"",run)

func handle_mouse(event: InputEvent) -> bool:
	if event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_RIGHT:
			dragging = event.pressed
			return true
		if event.pressed and event.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN]:
			distance = clampf(distance + (-1.5 if event.button_index == MOUSE_BUTTON_WHEEL_UP else 1.5),MIN_DISTANCE,MAX_DISTANCE)
			return true
	if event is InputEventMouseMotion and dragging:
		yaw = clampf(yaw-event.relative.x*0.003,-0.78,-0.18)
		return true
	return false

func reset_camera() -> void:
	yaw = DEFAULT_YAW
	distance = DEFAULT_DISTANCE
	focus_ready = false
	sync(0)

func sync(delta: float) -> void:
	if not is_instance_valid(game) or game.map_id != "ferry": return
	var logical: Vector2 = game.player
	var at := logical_to_world(logical)
	# v0.5 步伐：移動時兩拍一步的起伏與輕微壓扁，站定時緩慢呼吸。
	var base := at + Vector3(0,deck_height(logical)+0.015,0)
	var moved := 0.0 if last_hero == Vector3.INF else Vector2(base.x-last_hero.x,base.z-last_hero.z).length()
	last_hero = base
	var walking: bool = moved > 0.002 and delta > 0 and game.mode == "world"
	# 跑步步幅較長：每單位距離推進的步態相位較少，但速度快，步頻仍較高。
	if walking: walk_time += moved * (1.55 if game.running else 2.0)
	else: walk_time = 0.0
	hero_frame_index = 1 + int(walk_time / TAU * 8.0) % 8 if walking else 0
	# 身體起伏已畫進步行格內；這裡只處理轉身、呼吸與落地揚塵。
	if last_facing != game.facing:
		if last_facing >= 0 and delta > 0: turn_timer = 0.12
		last_facing = game.facing
	turn_timer = maxf(0.0, turn_timer - delta)
	var squash := turn_timer / 0.12
	hero.position = base
	hero.scale = Vector3(1.0 - squash * 0.22, 1.0 + squash * 0.04, 1.0)
	var frame := hero_frame_index
	var frames: Array = hero_walk_frames[game.facing]
	# 跑步格位於索引 10～17，對應步行 1～8。
	if walking and game.running and frames.size() >= 18: frame = hero_frame_index + 9
	if not walking and frames.size() > 9 and sin(phase * 1.7) > 0.35: frame = 9
	if rig != null:
		rig.set_pose(game.facing, ("run" if game.running else "walk") if walking else "idle", walk_time / TAU)
		hero.texture = rig.texture()
	else:
		hero.texture = frames[frame]
	if walking and hero_frame_index != last_frame_index and hero_frame_index in [3, 7]: kick_dust(base, game.running)
	last_frame_index = hero_frame_index
	# 步行畫布 104 px（人物 96 px）；人物高約 2.8 單位
	hero.pixel_size = 3.0 / hero.texture.get_height()
	hero.offset = Vector2(0,hero.texture.get_height()/2.0)
	# v0.5：鏡頭更貼近角色，角色維持在畫面中下方。
	var target := Vector3(clampf(at.x*0.70,-9,9),1.0,clampf(at.z*0.45,-3.5,2.0)-1.6)
	if not focus_ready:
		focus = target
		focus_ready = true
	else: focus = focus.lerp(target,1-exp(-delta*5))
	var pitch := deg_to_rad(PITCH_DEGREES)
	var offset := Vector3(sin(yaw)*cos(pitch),sin(pitch),cos(yaw)*cos(pitch))*distance
	camera.position = focus + offset
	camera.look_at(focus)
	update_focus(hero.position + Vector3(0,1.2,0))
	for id in labels:
		var position := projected(game.points[id])
		labels[id].position = position-Vector2(55,52)
		labels[id].visible = position.x > 25 and position.x < 1255 and position.y > 135 and position.y < 680 and logical.distance_to(game.points[id]) < 100
	if game.mode == "world": phase += delta
	else: dragging = false
	water_material.set_shader_parameter("phase",phase)
	if foam_material != null: foam_material.set_shader_parameter("phase",phase)
	if shaft_material != null: shaft_material.set_shader_parameter("phase",phase)
	for emitter in emitters: emitter.speed_scale = 1.0 if game.mode == "world" else 0.0
	foliage.set_shader_parameter("phase",phase)
	hanging_foliage.set_shader_parameter("phase",phase)
	for surface in leaf_cards: surface.set_shader_parameter("phase",phase)
	boat.position.y = -0.26+sin(phase*0.8)*0.055
	boat.rotation.z = sin(phase*0.5)*0.015
	for i in range(lanterns.size()): lanterns[i].light_energy = 2.6 + sin(phase*2.2+i*1.7)*0.13

## 落地揚塵：每次腳跟著地噴出幾粒淡米色塵點。
func kick_dust(at: Vector3, heavy := false) -> void:
	if dust == null:
		dust = CPUParticles3D.new()
		dust.one_shot = true
		dust.emitting = false
		dust.amount = 6
		dust.lifetime = 0.55
		dust.explosiveness = 1.0
		dust.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
		dust.emission_sphere_radius = 0.18
		dust.direction = Vector3(0, 1, 0)
		dust.spread = 75
		dust.initial_velocity_min = 0.25
		dust.initial_velocity_max = 0.6
		dust.gravity = Vector3(0, 0.15, 0)
		dust.damping_min = 1.5
		dust.damping_max = 2.5
		dust.scale_amount_min = 0.10
		dust.scale_amount_max = 0.18
		var grow := Curve.new()
		grow.add_point(Vector2(0, 0.5))
		grow.add_point(Vector2(1, 1.4))
		dust.scale_amount_curve = grow
		var ramp := Gradient.new()
		ramp.set_color(0, Color(1, 1, 1, 0.55))
		ramp.set_color(1, Color(1, 1, 1, 0))
		dust.color_ramp = ramp
		var quad := QuadMesh.new()
		var puff := StandardMaterial3D.new()
		puff.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		puff.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		puff.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
		puff.vertex_color_use_as_albedo = true
		puff.albedo_color = Color("e6d2ad")
		quad.material = puff
		dust.mesh = quad
		dust.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		dust.local_coords = false
		world.add_child(dust)
	dust.position = at + Vector3(0, 0.08, 0)
	dust.amount = 10 if heavy else 6
	dust.initial_velocity_max = 1.0 if heavy else 0.6
	dust.restart()

func update_focus(subject: Vector3) -> void:
	if dof == null: return
	var depth := camera.global_position.distance_to(subject)
	dof.dof_blur_far_distance = depth + 16.0
	dof.dof_blur_far_transition = 28.0
	dof.dof_blur_near_distance = maxf(2.0, depth - 12.0)
	dof.dof_blur_near_transition = 6.0

func _process(delta: float) -> void:
	sync(delta)
