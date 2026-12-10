extends Control

# 大胤 HD-2D 全 3D 像素化 ＋ 雙態長焦鎖角運鏡測試原型
# 對應規格：design/costume-bible.md v0.4（C 方案雙態運鏡 + material-swatches.glb）

var sub_container: SubViewportContainer
var sub_viewport: SubViewport
var world_root: Node3D
var cam_pivot: Node3D
var camera: Camera3D
var cam_attrs: CameraAttributesPractical
var world_env: WorldEnvironment
var sun_light: DirectionalLight3D
var rain_particles: GPUParticles3D
var lantern_lights: Array[OmniLight3D] = []

var player: Node3D
var player_body_pivot: Node3D
var player_hat_slot: Node3D
var npc_traveler: Node3D
var swatch_stand: Node3D

var is_duel_cam: bool = false
var is_rain_night: bool = true
var hat_equipped: bool = false
var show_swatches: bool = true
var pixel_shrink: int = 3
var walk_time: float = 0.0

# 雙態運鏡參數（C 方案：長焦透視鎖角）
const EXPLORE_PITCH := -40.0
const EXPLORE_YAW := 35.0
const EXPLORE_DIST := 15.5
const EXPLORE_FOV := 30.0

const DUEL_PITCH := -23.0
const DUEL_YAW := 22.0
const DUEL_DIST := 7.8
const DUEL_FOV := 26.0

var cam_tween: Tween
var status_label: Label
var btn_cam: Button
var btn_hat: Button
var btn_weather: Button
var btn_swatch: Button
var pixel_buttons: Array[Button] = []

var ui_font: SystemFont


func _ready() -> void:
	ui_font = SystemFont.new()
	ui_font.font_names = PackedStringArray(["PingFang TC", "Heiti TC", "Noto Sans CJK TC", "Microsoft JhengHei"])

	_setup_viewport()
	_setup_environment()
	_build_courtyard_scene()
	_build_player_zhenyue()
	_build_npc_traveler()
	_load_material_swatches()
	_setup_rain_particles()
	_setup_camera()
	_build_hud()
	_apply_lighting_mode(true)
	_update_status_text()


func _setup_viewport() -> void:
	sub_container = SubViewportContainer.new()
	sub_container.set_anchors_preset(Control.PRESET_FULL_RECT)
	sub_container.stretch = true
	sub_container.stretch_shrink = pixel_shrink
	sub_container.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	add_child(sub_container)

	sub_viewport = SubViewport.new()
	sub_viewport.msaa_3d = Viewport.MSAA_DISABLED
	sub_viewport.handle_input_locally = false
	sub_viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	sub_container.add_child(sub_viewport)

	world_root = Node3D.new()
	world_root.name = "WorldRoot"
	sub_viewport.add_child(world_root)


func _setup_environment() -> void:
	world_env = WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	var sky := Sky.new()
	var sky_mat := ProceduralSkyMaterial.new()
	sky_mat.sky_top_color = Color("#18212E")
	sky_mat.sky_horizon_color = Color("#34404F")
	sky_mat.ground_bottom_color = Color("#1B1F26")
	sky_mat.ground_horizon_color = Color("#2C3540")
	sky.sky_material = sky_mat
	env.sky = sky

	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_energy = 0.45
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.glow_enabled = true
	env.glow_intensity = 0.55
	env.glow_bloom = 0.25
	env.fog_enabled = true
	env.fog_light_color = Color("#2A3544")
	env.fog_density = 0.016
	world_env.environment = env

	cam_attrs = CameraAttributesPractical.new()
	cam_attrs.dof_blur_far_enabled = true
	cam_attrs.dof_blur_far_distance = 22.0
	cam_attrs.dof_blur_far_transition = 8.0
	cam_attrs.dof_blur_near_enabled = true
	cam_attrs.dof_blur_near_distance = 6.5
	cam_attrs.dof_blur_near_transition = 3.5
	cam_attrs.dof_blur_amount = 0.08
	world_env.camera_attributes = cam_attrs
	world_root.add_child(world_env)

	sun_light = DirectionalLight3D.new()
	sun_light.rotation_degrees = Vector3(-48.0, -32.0, 0.0)
	sun_light.shadow_enabled = true
	sun_light.shadow_bias = 0.05
	world_root.add_child(sun_light)


func _make_mat(hex: String, roughness: float = 0.8, metallic: float = 0.0, emission_hex: String = "", emission_energy: float = 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(hex)
	m.roughness = roughness
	m.metallic = metallic
	if emission_hex != "":
		m.emission_enabled = true
		m.emission = Color(emission_hex)
		m.emission_energy_multiplier = emission_energy
	return m


func _add_box(parent: Node3D, size: Vector3, pos: Vector3, mat: Material, rot_deg: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = size
	mi.mesh = mesh
	mi.material_override = mat
	mi.position = pos
	mi.rotation_degrees = rot_deg
	parent.add_child(mi)
	return mi


func _add_cyl(parent: Node3D, top_r: float, bot_r: float, h: float, pos: Vector3, mat: Material, radial: int = 10) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var mesh := CylinderMesh.new()
	mesh.top_radius = top_r
	mesh.bottom_radius = bot_r
	mesh.height = h
	mesh.radial_segments = radial
	mi.mesh = mesh
	mi.material_override = mat
	mi.position = pos
	parent.add_child(mi)
	return mi


func _build_courtyard_scene() -> void:
	var scene_root := Node3D.new()
	scene_root.name = "Courtyard"
	world_root.add_child(scene_root)

	var mat_wet_stone := _make_mat("#3D434B", 0.24, 0.05)
	var mat_puddle := _make_mat("#262D36", 0.06, 0.15)
	var mat_wall := _make_mat("#545960", 0.86, 0.0)
	var mat_pillar := _make_mat("#7A312B", 0.62, 0.0)
	var mat_roof := _make_mat("#2A3038", 0.55, 0.05)
	var mat_wood := _make_mat("#4C392C", 0.78, 0.0)
	var mat_water := _make_mat("#1F333B", 0.08, 0.1)
	var mat_lantern_glow := _make_mat("#FFE0A0", 0.3, 0.0, "#FF9E3D", 3.2)

	# 潮濕青石板廣場
	_add_box(scene_root, Vector3(26.0, 0.4, 24.0), Vector3(0.0, -0.2, 0.0), mat_wet_stone)
	# 雨水反光水窪區塊
	_add_box(scene_root, Vector3(3.8, 0.02, 2.4), Vector3(-1.4, 0.01, 1.5), mat_puddle)
	_add_box(scene_root, Vector3(2.8, 0.02, 2.2), Vector3(1.8, 0.01, -0.6), mat_puddle)
	_add_box(scene_root, Vector3(4.5, 0.02, 1.8), Vector3(0.2, 0.01, 3.6), mat_puddle)

	# 右側河道與石拱橋意象
	_add_box(scene_root, Vector3(6.0, 0.1, 24.0), Vector3(9.5, -0.15, 0.0), mat_water)
	_add_box(scene_root, Vector3(1.0, 0.5, 24.0), Vector3(6.5, 0.05, 0.0), mat_wall)
	_add_box(scene_root, Vector3(4.6, 0.35, 3.2), Vector3(8.5, 0.45, -1.5), mat_wall)
	_add_box(scene_root, Vector3(4.6, 0.55, 0.2), Vector3(8.5, 0.9, -3.0), mat_wall)
	_add_box(scene_root, Vector3(4.6, 0.55, 0.2), Vector3(8.5, 0.9, 0.0), mat_wall)

	# 北側唐風城門與朱紅門柱
	_add_box(scene_root, Vector3(16.0, 4.8, 2.0), Vector3(-1.0, 2.4, -7.2), mat_wall)
	_add_box(scene_root, Vector3(4.2, 3.6, 2.3), Vector3(0.0, 1.8, -7.2), _make_mat("#1C2026", 0.9))
	# 城門兩側朱紅立柱
	_add_cyl(scene_root, 0.28, 0.3, 4.8, Vector3(-2.3, 2.4, -6.0), mat_pillar, 8)
	_add_cyl(scene_root, 0.28, 0.3, 4.8, Vector3(2.3, 2.4, -6.0), mat_pillar, 8)
	_add_cyl(scene_root, 0.26, 0.28, 4.8, Vector3(-5.5, 2.4, -6.0), mat_pillar, 8)
	_add_cyl(scene_root, 0.26, 0.28, 4.8, Vector3(5.5, 2.4, -6.0), mat_pillar, 8)
	# 城樓飛簷屋頂
	_add_box(scene_root, Vector3(14.5, 0.5, 4.6), Vector3(0.0, 5.1, -6.6), mat_roof)
	_add_box(scene_root, Vector3(10.5, 2.2, 3.4), Vector3(0.0, 6.4, -6.8), mat_pillar)
	_add_box(scene_root, Vector3(12.2, 0.6, 4.8), Vector3(0.0, 7.6, -6.8), mat_roof)

	# 西側木構茶館屋簷（提供景深前景與遮擋感）
	_add_box(scene_root, Vector3(4.2, 3.4, 7.0), Vector3(-7.6, 1.7, 0.5), _make_mat("#7A7367", 0.85))
	_add_box(scene_root, Vector3(5.6, 0.45, 8.2), Vector3(-7.4, 3.6, 0.5), mat_roof, Vector3(0.0, 0.0, -14.0))
	# 前景角落屋頂（強化移軸景深前景層次）
	_add_box(scene_root, Vector3(5.2, 1.8, 3.2), Vector3(-5.8, 0.9, 7.6), mat_roof, Vector3(12.0, 0.0, 0.0))

	# 4 盞唐風紙燈籠柱（暖光反射在濕石板上）
	var lantern_positions := [
		Vector3(-3.4, 0.0, -4.6),
		Vector3(3.4, 0.0, -4.6),
		Vector3(-4.6, 0.0, 2.8),
		Vector3(4.8, 0.0, 3.2),
	]
	for p in lantern_positions:
		_add_box(scene_root, Vector3(0.16, 2.7, 0.16), p + Vector3(0.0, 1.35, 0.0), mat_wood)
		_add_box(scene_root, Vector3(0.75, 0.12, 0.12), p + Vector3(0.32, 2.55, 0.0), mat_wood)
		_add_cyl(scene_root, 0.22, 0.22, 0.48, p + Vector3(0.62, 2.2, 0.0), mat_lantern_glow, 8)
		var light := OmniLight3D.new()
		light.position = p + Vector3(0.62, 2.1, 0.0)
		light.light_color = Color("#FFA447")
		light.light_energy = 2.6
		light.omni_range = 9.5
		light.omni_attenuation = 1.4
		scene_root.add_child(light)
		lantern_lights.append(light)


func _build_player_zhenyue() -> void:
	# 女 20 鎮岳司捕快（1.70 m 低模 3D 結構原型，鎖定 costume-bible.md v0.4 色碼）
	player = Node3D.new()
	player.name = "Player_Zhenyue"
	player.position = Vector3(-1.3, 0.0, 0.8)
	world_root.add_child(player)

	player_body_pivot = Node3D.new()
	player.add_child(player_body_pivot)

	var mat_charcoal := _make_mat("#2F3439", 0.79, 0.0)   # 主色：玄黑
	var mat_slate := _make_mat("#51575D", 0.79, 0.0)      # 輔色：石灰裡布
	var mat_gilt := _make_mat("#C5A05A", 0.31, 1.0)       # 點綴：舊金
	var mat_skin := _make_mat("#DFC4B0", 0.68, 0.0)
	var mat_hair := _make_mat("#1C1D21", 0.65, 0.0)
	var mat_boot := _make_mat("#2A221E", 0.66, 0.0)
	var mat_cord := _make_mat("#9E3A32", 0.75, 0.0)       # 右腕褪朱繩
	var mat_iron := _make_mat("#2B2E35", 0.45, 0.7)

	# 雙靴與褶褲下襬
	_add_cyl(player_body_pivot, 0.09, 0.1, 0.48, Vector3(-0.12, 0.24, 0.0), mat_boot, 8)
	_add_cyl(player_body_pivot, 0.09, 0.1, 0.48, Vector3(0.12, 0.24, 0.0), mat_boot, 8)
	_add_cyl(player_body_pivot, 0.22, 0.36, 0.68, Vector3(0.0, 0.62, 0.0), mat_slate, 10)
	# 玄黑開衩外袍裙襬
	_add_box(player_body_pivot, Vector3(0.46, 0.66, 0.32), Vector3(0.0, 0.64, -0.04), mat_charcoal)
	# 上身交領巡服
	_add_box(player_body_pivot, Vector3(0.42, 0.56, 0.24), Vector3(0.0, 1.18, 0.0), mat_charcoal)
	# 窄腰封＋金扣
	_add_box(player_body_pivot, Vector3(0.44, 0.12, 0.27), Vector3(0.0, 0.96, 0.0), _make_mat("#3B3028", 0.58))
	_add_box(player_body_pivot, Vector3(0.08, 0.08, 0.29), Vector3(0.0, 0.96, 0.0), mat_gilt)

	# 左肩三層錯落短披（鎮岳司 v3 核心剪影，穿戴者左側 = +X）
	_add_box(player_body_pivot, Vector3(0.28, 0.12, 0.34), Vector3(0.24, 1.41, 0.0), mat_charcoal, Vector3(0.0, 0.0, -18.0))
	_add_box(player_body_pivot, Vector3(0.32, 0.12, 0.36), Vector3(0.28, 1.31, 0.0), mat_charcoal, Vector3(0.0, 0.0, -22.0))
	_add_box(player_body_pivot, Vector3(0.36, 0.11, 0.38), Vector3(0.31, 1.21, 0.0), mat_charcoal, Vector3(0.0, 0.0, -25.0))

	# 雙臂＋右腕褪朱繩
	_add_cyl(player_body_pivot, 0.07, 0.06, 0.52, Vector3(-0.27, 1.14, 0.0), mat_charcoal, 8)
	_add_cyl(player_body_pivot, 0.07, 0.06, 0.52, Vector3(0.27, 1.14, 0.0), mat_charcoal, 8)
	_add_cyl(player_body_pivot, 0.065, 0.065, 0.06, Vector3(-0.27, 0.92, 0.0), mat_cord, 8)

	# 右腰直式山字金令牌（穿戴者右側 = -X）
	_add_box(player_body_pivot, Vector3(0.04, 0.24, 0.11), Vector3(-0.26, 0.78, 0.05), mat_gilt)
	# 左腰環首橫刀（黑鞘＋金環首，穿戴者左側 = +X）
	var sword := Node3D.new()
	sword.position = Vector3(0.27, 0.88, -0.02)
	sword.rotation_degrees = Vector3(-42.0, 0.0, 10.0)
	player_body_pivot.add_child(sword)
	_add_box(sword, Vector3(0.05, 0.92, 0.07), Vector3(0.0, -0.25, 0.0), mat_iron)
	_add_cyl(sword, 0.055, 0.055, 0.04, Vector3(0.0, 0.34, 0.0), mat_gilt, 8)

	# 頭部與高馬尾
	var head := MeshInstance3D.new()
	var sphere := SphereMesh.new()
	sphere.radius = 0.14
	sphere.height = 0.28
	head.mesh = sphere
	head.material_override = mat_skin
	head.position = Vector3(0.0, 1.60, 0.0)
	player_body_pivot.add_child(head)

	_add_cyl(player_body_pivot, 0.15, 0.14, 0.14, Vector3(0.0, 1.66, -0.01), mat_hair, 10)
	# 高馬尾（背面辨識核心）
	_add_cyl(player_body_pivot, 0.06, 0.03, 0.48, Vector3(0.0, 1.54, -0.22), mat_hair, 8)
	_add_cyl(player_body_pivot, 0.07, 0.07, 0.05, Vector3(0.0, 1.74, -0.11), mat_gilt, 8)

	# 模組化遮掩槽位：slot_mask_face（竹編大笠 item_mask_bambooli，按 H 即時穿脫）
	player_hat_slot = Node3D.new()
	player_hat_slot.name = "slot_mask_face"
	player_hat_slot.position = Vector3(0.0, 1.74, 0.0)
	player_hat_slot.visible = hat_equipped
	player_body_pivot.add_child(player_hat_slot)
	_add_cyl(player_hat_slot, 0.04, 0.42, 0.20, Vector3(0.0, 0.06, 0.0), _make_mat("#A68A5B", 0.88), 12)


func _build_npc_traveler() -> void:
	# 對峙對象：竹笠粗麻斗篷浪客
	npc_traveler = Node3D.new()
	npc_traveler.name = "NPC_Traveler"
	npc_traveler.position = Vector3(1.6, 0.0, -1.6)
	npc_traveler.rotation_degrees = Vector3(0.0, -40.0, 0.0)
	world_root.add_child(npc_traveler)

	var mat_linen := _make_mat("#8B795C", 0.90)
	var mat_cloak := _make_mat("#6D5B47", 0.88)
	var mat_hat := _make_mat("#B09562", 0.88)
	var mat_dark := _make_mat("#35302B", 0.78)

	_add_cyl(npc_traveler, 0.1, 0.11, 0.55, Vector3(-0.13, 0.28, 0.0), mat_dark, 8)
	_add_cyl(npc_traveler, 0.1, 0.11, 0.55, Vector3(0.13, 0.28, 0.0), mat_dark, 8)
	_add_cyl(npc_traveler, 0.26, 0.42, 0.95, Vector3(0.0, 0.92, 0.0), mat_linen, 10)
	_add_cyl(npc_traveler, 0.28, 0.48, 0.65, Vector3(0.0, 1.18, -0.02), mat_cloak, 10)
	_add_cyl(npc_traveler, 0.05, 0.48, 0.22, Vector3(0.0, 1.72, 0.0), mat_hat, 12)
	_add_box(npc_traveler, Vector3(0.06, 0.85, 0.07), Vector3(-0.28, 0.82, 0.08), mat_dark, Vector3(48.0, 0.0, -10.0))


func _load_material_swatches() -> void:
	swatch_stand = Node3D.new()
	swatch_stand.name = "MaterialSwatchesStand"
	swatch_stand.position = Vector3(3.4, 0.0, 1.8)
	world_root.add_child(swatch_stand)

	# 木質展示台
	_add_box(swatch_stand, Vector3(2.8, 0.65, 1.3), Vector3(0.0, 0.32, 0.0), _make_mat("#4A3A2E", 0.82))

	# 直接載入專案的 material-swatches.glb
	var glb_res := load("res://assets/material-swatches.glb")
	if glb_res is PackedScene:
		var inst: Node = glb_res.instantiate()
		if inst is Node3D:
			var inst3d := inst as Node3D
			inst3d.position = Vector3(0.0, 0.92, 0.0)
			inst3d.scale = Vector3(0.45, 0.45, 0.45)
			swatch_stand.add_child(inst3d)
	else:
		# 保底：若尚未匯入完成，用程式球體提示
		var hint_sphere := MeshInstance3D.new()
		var sm := SphereMesh.new()
		sm.radius = 0.25
		hint_sphere.mesh = sm
		hint_sphere.position = Vector3(0.0, 0.95, 0.0)
		hint_sphere.material_override = _make_mat("#CCA25B", 0.31, 1.0)
		swatch_stand.add_child(hint_sphere)

	# 試光檯專用補光（方便直接觀察 10 顆 PBR 材質粗糙度與金屬度）
	var stand_light := OmniLight3D.new()
	stand_light.position = Vector3(0.0, 2.2, 0.8)
	stand_light.light_color = Color("#FFF0D4")
	stand_light.light_energy = 2.0
	stand_light.omni_range = 4.5
	swatch_stand.add_child(stand_light)


func _setup_rain_particles() -> void:
	rain_particles = GPUParticles3D.new()
	rain_particles.amount = 260
	rain_particles.lifetime = 0.9
	rain_particles.position = Vector3(0.0, 9.0, 0.0)

	var pmat := ParticleProcessMaterial.new()
	pmat.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pmat.emission_box_extents = Vector3(11.0, 1.0, 10.0)
	pmat.direction = Vector3(-0.12, -1.0, 0.05)
	pmat.spread = 2.0
	pmat.initial_velocity_min = 11.0
	pmat.initial_velocity_max = 14.0
	pmat.gravity = Vector3(0.0, -4.0, 0.0)
	rain_particles.process_material = pmat

	var drop_mesh := BoxMesh.new()
	drop_mesh.size = Vector3(0.025, 0.55, 0.025)
	var drop_mat := _make_mat("#B9CBE0", 0.2, 0.0, "#A9C0DA", 0.5)
	drop_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	drop_mat.albedo_color.a = 0.45
	drop_mesh.material = drop_mat
	rain_particles.draw_pass_1 = drop_mesh

	world_root.add_child(rain_particles)


func _setup_camera() -> void:
	cam_pivot = Node3D.new()
	cam_pivot.position = player.position + Vector3(0.0, 1.0, 0.0)
	cam_pivot.rotation_degrees = Vector3(EXPLORE_PITCH, EXPLORE_YAW, 0.0)
	world_root.add_child(cam_pivot)

	camera = Camera3D.new()
	camera.position = Vector3(0.0, 0.0, EXPLORE_DIST)
	camera.fov = EXPLORE_FOV
	camera.near = 0.2
	camera.far = 120.0
	camera.current = true
	cam_pivot.add_child(camera)


func _build_hud() -> void:
	var panel := PanelContainer.new()
	panel.position = Vector2(16, 16)
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.09, 0.11, 0.14, 0.84)
	style.border_color = Color("#C5A05A")
	style.set_border_width_all(1)
	style.set_corner_radius_all(6)
	style.set_content_margin_all(12)
	panel.add_theme_stylebox_override("panel", style)
	add_child(panel)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 8)
	panel.add_child(vbox)

	var title := Label.new()
	title.text = "大胤 HD-2D · 全 3D 像素化與雙態運鏡測試"
	title.add_theme_font_override("font", ui_font)
	title.add_theme_font_size_override("font_size", 16)
	title.add_theme_color_override("font_color", Color("#E6D2A2"))
	vbox.add_child(title)

	status_label = Label.new()
	status_label.add_theme_font_override("font", ui_font)
	status_label.add_theme_font_size_override("font_size", 13)
	status_label.add_theme_color_override("font_color", Color("#D8DEE6"))
	vbox.add_child(status_label)

	var row1 := HBoxContainer.new()
	row1.add_theme_constant_override("separation", 6)
	vbox.add_child(row1)

	btn_cam = _make_btn("Space 切換對峙推鏡", _toggle_camera_mode)
	btn_hat = _make_btn("H 戴上竹編大笠", _toggle_hat)
	btn_weather = _make_btn("R 切換黃昏光", _toggle_weather)
	btn_swatch = _make_btn("M 隱藏材質球", _toggle_swatches)
	row1.add_child(btn_cam)
	row1.add_child(btn_hat)
	row1.add_child(btn_weather)
	row1.add_child(btn_swatch)

	var row2 := HBoxContainer.new()
	row2.add_theme_constant_override("separation", 6)
	vbox.add_child(row2)

	var px_lbl := Label.new()
	px_lbl.text = "像素化顆粒："
	px_lbl.add_theme_font_override("font", ui_font)
	px_lbl.add_theme_font_size_override("font_size", 13)
	px_lbl.add_theme_color_override("font_color", Color("#B9C3CE"))
	row2.add_child(px_lbl)

	var labels := ["1x 原生3D", "2x 精細像素", "3x 經典像素", "4x 粗顆粒"]
	for i in range(4):
		var shrink_val := i + 1
		var b := _make_btn(labels[i], _set_pixel_shrink.bind(shrink_val))
		row2.add_child(b)
		pixel_buttons.append(b)

	var hint := Label.new()
	hint.text = "操作：WASD / 方向鍵移動女捕快（走近右側木台可細看 10 顆 PBR 材質球）"
	hint.add_theme_font_override("font", ui_font)
	hint.add_theme_font_size_override("font_size", 12)
	hint.add_theme_color_override("font_color", Color("#9AA6B2"))
	vbox.add_child(hint)


func _make_btn(text_val: String, cb: Callable) -> Button:
	var b := Button.new()
	b.text = text_val
	b.focus_mode = Control.FOCUS_NONE
	b.add_theme_font_override("font", ui_font)
	b.add_theme_font_size_override("font_size", 13)
	b.pressed.connect(cb)
	return b


func _process(delta: float) -> void:
	# 角色 WASD / 方向鍵移動（對齊鎖定攝影機水平朝向）
	var input_vec := Vector2.ZERO
	if Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP):
		input_vec.y -= 1.0
	if Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN):
		input_vec.y += 1.0
	if Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT):
		input_vec.x -= 1.0
	if Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT):
		input_vec.x += 1.0

	if input_vec.length() > 0.05 and not is_duel_cam:
		input_vec = input_vec.normalized()
		var yaw_rad := deg_to_rad(cam_pivot.rotation_degrees.y)
		var forward := Vector3(-sin(yaw_rad), 0.0, -cos(yaw_rad))
		var right := Vector3(cos(yaw_rad), 0.0, -sin(yaw_rad))
		var move_dir := (right * input_vec.x - forward * input_vec.y).normalized()

		var next_pos := player.position + move_dir * 4.2 * delta
		next_pos.x = clampf(next_pos.x, -4.8, 5.2)
		next_pos.z = clampf(next_pos.z, -5.0, 5.2)
		player.position = next_pos

		var target_yaw := atan2(move_dir.x, move_dir.z)
		player.rotation.y = lerp_angle(player.rotation.y, target_yaw, 12.0 * delta)

		walk_time += delta * 11.0
		player_body_pivot.position.y = absf(sin(walk_time)) * 0.07
	else:
		player_body_pivot.position.y = lerpf(player_body_pivot.position.y, 0.0, 10.0 * delta)

	# 探索模式下平滑跟隨主角
	if not is_duel_cam:
		var target_pivot := player.position + Vector3(0.0, 1.0, 0.0)
		cam_pivot.position = cam_pivot.position.lerp(target_pivot, 6.0 * delta)


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		match event.keycode:
			KEY_SPACE:
				_toggle_camera_mode()
			KEY_H:
				_toggle_hat()
			KEY_R:
				_toggle_weather()
			KEY_M:
				_toggle_swatches()
			KEY_1:
				_set_pixel_shrink(1)
			KEY_2:
				_set_pixel_shrink(2)
			KEY_3:
				_set_pixel_shrink(3)
			KEY_4:
				_set_pixel_shrink(4)


func _toggle_camera_mode() -> void:
	is_duel_cam = not is_duel_cam
	if cam_tween:
		cam_tween.kill()
	cam_tween = create_tween().set_parallel(true).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)

	if is_duel_cam:
		# 對峙模式：聚焦在女捕快與浪客中點，推近壓低至 23° 並拉強移軸景深
		var mid := (player.position + npc_traveler.position) * 0.5 + Vector3(0.0, 1.05, 0.0)
		var face_dir := (npc_traveler.position - player.position)
		player.rotation.y = atan2(face_dir.x, face_dir.z)
		cam_tween.tween_property(cam_pivot, "position", mid, 0.65)
		cam_tween.tween_property(cam_pivot, "rotation_degrees", Vector3(DUEL_PITCH, DUEL_YAW, 0.0), 0.65)
		cam_tween.tween_property(camera, "position", Vector3(0.0, 0.0, DUEL_DIST), 0.65)
		cam_tween.tween_property(camera, "fov", DUEL_FOV, 0.65)
		cam_tween.tween_property(cam_attrs, "dof_blur_far_distance", 11.5, 0.65)
		cam_tween.tween_property(cam_attrs, "dof_blur_amount", 0.14, 0.65)
	else:
		# 探索模式：拉高回 40° 俯角方便跑圖
		var target := player.position + Vector3(0.0, 1.0, 0.0)
		cam_tween.tween_property(cam_pivot, "position", target, 0.65)
		cam_tween.tween_property(cam_pivot, "rotation_degrees", Vector3(EXPLORE_PITCH, EXPLORE_YAW, 0.0), 0.65)
		cam_tween.tween_property(camera, "position", Vector3(0.0, 0.0, EXPLORE_DIST), 0.65)
		cam_tween.tween_property(camera, "fov", EXPLORE_FOV, 0.65)
		cam_tween.tween_property(cam_attrs, "dof_blur_far_distance", 22.0, 0.65)
		cam_tween.tween_property(cam_attrs, "dof_blur_amount", 0.08, 0.65)

	_update_status_text()


func _toggle_hat() -> void:
	hat_equipped = not hat_equipped
	player_hat_slot.visible = hat_equipped
	_update_status_text()


func _toggle_weather() -> void:
	is_rain_night = not is_rain_night
	_apply_lighting_mode(is_rain_night)
	_update_status_text()


func _toggle_swatches() -> void:
	show_swatches = not show_swatches
	swatch_stand.visible = show_swatches
	_update_status_text()


func _set_pixel_shrink(val: int) -> void:
	pixel_shrink = val
	sub_container.stretch_shrink = pixel_shrink
	_update_status_text()


func _apply_lighting_mode(rain_mode: bool) -> void:
	rain_particles.emitting = rain_mode
	var env := world_env.environment
	if rain_mode:
		sun_light.light_color = Color("#9CB6D9")
		sun_light.light_energy = 0.85
		env.ambient_light_energy = 0.42
		env.fog_light_color = Color("#2A3544")
		env.fog_density = 0.017
		for l in lantern_lights:
			l.light_energy = 2.8
	else:
		sun_light.light_color = Color("#FFBE78")
		sun_light.light_energy = 1.65
		env.ambient_light_energy = 0.62
		env.fog_light_color = Color("#876953")
		env.fog_density = 0.010
		for l in lantern_lights:
			l.light_energy = 1.4


func _update_status_text() -> void:
	var cam_txt := "對峙／戰鬥推鏡（俯角 23° / FOV 26°）" if is_duel_cam else "探索跑圖（俯角 40° / FOV 30°）"
	var wx_txt := "雨夜冷月" if is_rain_night else "黃昏暖陽"
	var hat_txt := "已戴上" if hat_equipped else "未配戴"
	status_label.text = "運鏡：%s ｜ 像素：%dx ｜ 天候：%s ｜ 竹笠：%s" % [cam_txt, pixel_shrink, wx_txt, hat_txt]
	btn_cam.text = "Space 回探索 40°" if is_duel_cam else "Space 切換對峙 23°"
	btn_hat.text = "H 脫下竹編大笠" if hat_equipped else "H 戴上竹編大笠"
	btn_weather.text = "R 切換黃昏光" if is_rain_night else "R 切換雨夜"
	btn_swatch.text = "M 隱藏材質球" if show_swatches else "M 顯示材質球"
