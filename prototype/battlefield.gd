extends Control
const Model = preload("res://field_model.gd")
const Actor = preload("res://field_actor.gd")
const Ground = preload("res://field_ground.gdshader")
var game: Node
var mission := false
var model = Model.new()
var viewport: SubViewport
var world := Node3D.new()
var camera := Camera3D.new()
var actors: Array[Node3D] = []
var badges: Array[Control] = []
var timeline: HBoxContainer
var command_row: HBoxContainer
var description: Label
var status: Label
var event_log: Label
var formation_hint: Label
var current_name: Label
var selected := 6
var ranged := false
var relay_mode := false
var busy := false
var auto_enemies := true
var animations := true
var enemy_delay := 0.0
var orbit_yaw := 0.0
var orbit_pitch := 0.49
var orbit_distance := 26.0
var dragging := false
var enemy_pause := false
var camera_note: Label
var return_button: Button
var support_row: HBoxContainer
var reserve_panel: PanelContainer
var heal_mode := false
var reserve_mode := false
var replacement_slot := -1

func stone(color: Color) -> StandardMaterial3D:
	var result := StandardMaterial3D.new()
	result.albedo_color = color
	result.roughness = 0.88
	return result

func block(at: Vector3, size: Vector3, color: Color, parent: Node = null) -> MeshInstance3D:
	if parent == null: parent = world
	var object := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = size
	object.mesh = mesh
	object.material_override = stone(color)
	object.position = at
	parent.add_child(object)
	return object

func label_at(text: String, at: Vector2, extent: Vector2, font_size := 18, color := Color("eee3cc"), parent: Node = null) -> Label:
	if parent == null: parent = self
	var label := Label.new()
	label.text = text
	label.position = at
	label.size = extent
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(label)
	return label

func panel_at(at: Vector2, extent: Vector2) -> Panel:
	var panel := Panel.new()
	panel.position = at
	panel.size = extent
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.035, 0.075, 0.063, 0.96)
	style.border_color = Color("766e51")
	style.set_border_width_all(1)
	style.set_corner_radius_all(7)
	panel.add_theme_stylebox_override("panel", style)
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(panel)
	return panel

func button(text: String, callback: Callable, width := 130.0, parent: Node = null) -> Button:
	if parent == null: parent = command_row
	var control := Button.new()
	control.text = text
	control.custom_minimum_size = Vector2(width, 42)
	control.pressed.connect(callback)
	parent.add_child(control)
	return control

func _ready() -> void:
	if not is_instance_valid(game): get_window().title = "槐里初探 · 六人隊伍立體戰場"
	var font := SystemFont.new()
	font.font_names = PackedStringArray(["Microsoft JhengHei", "Noto Sans CJK TC", "Microsoft YaHei"])
	theme = Theme.new()
	theme.default_font = font
	theme.default_font_size = 18
	for name in ["normal", "hover", "pressed", "focus"]:
		var style := StyleBoxFlat.new()
		style.bg_color = Color("355447") if name == "hover" else Color("20392e")
		style.border_color = Color("8c805e")
		style.set_border_width_all(1)
		style.set_corner_radius_all(5)
		theme.set_stylebox(name, "Button", style)
	build_world()
	build_hud()
	refresh()

func build_world() -> void:
	var container := SubViewportContainer.new()
	container.size = Vector2(1280, 800)
	container.stretch = true
	container.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(container)
	viewport = SubViewport.new()
	viewport.size = Vector2i(1280, 800)
	viewport.own_world_3d = true
	viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	viewport.msaa_3d = Viewport.MSAA_2X
	container.add_child(viewport)
	viewport.add_child(world)
	var environment := WorldEnvironment.new()
	var settings := Environment.new()
	settings.background_mode = Environment.BG_COLOR
	settings.background_color = Color("9daeb0")
	settings.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	settings.ambient_light_color = Color("becbd0")
	settings.ambient_light_energy = 0.48
	environment.environment = settings
	world.add_child(environment)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-48, -32, 0)
	sun.light_color = Color("ffdfb4")
	sun.light_energy = 0.95
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 65
	world.add_child(sun)
	var floor := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(80, 80)
	floor.mesh = plane
	var ground_material := ShaderMaterial.new()
	ground_material.shader = Ground
	floor.material_override = ground_material
	world.add_child(floor)
	# Raised arena border and distant scenery are real geometry.
	for z in [-8.0, 8.0]:
		block(Vector3(0, 0.08, z), Vector3(22, 0.16, 0.38), Color("777767"))
	for x in [-11.0, 11.0]:
		block(Vector3(x, 0.08, 0), Vector3(0.38, 0.16, 16.4), Color("777767"))
	for i in range(19):
		block(Vector3(-13.5 + i * 1.5, 0.65, -10), Vector3(1.42, 1.3, 0.65), Color("53574d"))
	var distant := MeshInstance3D.new()
	var backplate := QuadMesh.new()
	backplate.size = Vector2(70, 24)
	distant.mesh = backplate
	distant.position = Vector3(0, 9.5, -20)
	var backdrop_material := StandardMaterial3D.new()
	backdrop_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	backdrop_material.albedo_texture = load("res://art/battlefield-v1/distant-estate.png")
	backdrop_material.cull_mode = BaseMaterial3D.CULL_DISABLED
	distant.material_override = backdrop_material
	world.add_child(distant)
	build_pavilion(Vector3(-8, 0, -13.5))
	build_pavilion(Vector3(8, 0, -13.5))
	for x in [-12.0, 12.0]:
		for z in [-6.5, 6.5]:
			block(Vector3(x, 1.9, z), Vector3(0.16, 3.8, 0.16), Color("524435"))
			var lantern := MeshInstance3D.new()
			var lamp := SphereMesh.new()
			lamp.radius = 0.38
			lamp.height = 0.9
			lantern.mesh = lamp
			lantern.position = Vector3(x, 3.0, z)
			var glow := stone(Color("c7793b"))
			glow.emission_enabled = true
			glow.emission = Color("6a331d")
			lantern.material_override = glow
			world.add_child(lantern)
	world.add_child(camera)
	camera.current = true
	camera.fov = 43
	camera.near = 0.1
	camera.far = 120
	update_camera()
	for unit in model.units:
		var actor := Actor.new()
		world.add_child(actor)
		actor.configure(unit)
		actor.position = model.position_for(unit.id)
		actors.append(actor)

func build_tree(at: Vector3, size: float) -> void:
	var tree := Node3D.new()
	tree.position = at
	tree.scale = Vector3.ONE * size
	world.add_child(tree)
	block(Vector3(0, 2.0, 0), Vector3(0.65, 4, 0.65), Color("64523c"), tree)
	for i in range(10):
		var crown := MeshInstance3D.new()
		var mesh := SphereMesh.new()
		mesh.radius = 1.3 + (i % 3) * 0.23
		mesh.height = 1.9
		mesh.radial_segments = 20
		mesh.rings = 10
		crown.mesh = mesh
		crown.position = Vector3(sin(i * 2.4) * 1.7, 4.3 + (i % 3) * 0.55, cos(i * 2.4) * 1.4)
		crown.material_override = stone(Color("354c38") if i % 2 else Color("4b5b3a"))
		tree.add_child(crown)

func build_pavilion(at: Vector3) -> void:
	var pavilion := Node3D.new()
	pavilion.position = at
	world.add_child(pavilion)
	block(Vector3(0, 0.2, 0), Vector3(5.8, 0.4, 4.5), Color("84877c"), pavilion)
	for x in [-2.3, 2.3]:
		for z in [-1.7, 1.7]: block(Vector3(x, 2.1, z), Vector3(0.28, 3.8, 0.28), Color("603d2e"), pavilion)
	for side in [-1, 1]:
		var roof := block(Vector3(side * 1.45, 4.25, 0), Vector3(3.4, 0.22, 5.3), Color("424f50"), pavilion)
		roof.rotation.z = -side * 0.28
		for line in range(11):
			var tile := block(Vector3(side * 1.45, 4.38, -2.5 + line * 0.5), Vector3(3.4, 0.065, 0.08), Color("667476"), pavilion)
			tile.rotation.z = -side * 0.28
	block(Vector3(0, 4.8, 0), Vector3(0.26, 0.25, 5.45), Color("697674"), pavilion)

func build_hud() -> void:
	panel_at(Vector2(18, 15), Vector2(1244, 123))
	label_at("槐下驛 · 林前合練" if mission else "槐下驛 · 林前演武場", Vector2(36, 24), Vector2(500, 30), 24, Color("d2b47d"))
	label_at("隊伍戰   我方 6 人 · 敵方 6 人 · 替補席 4", Vector2(650, 31), Vector2(580, 25), 18, Color("b4c6ad"))
	timeline = HBoxContainer.new()
	timeline.position = Vector2(35, 73)
	timeline.add_theme_constant_override("separation", 6)
	add_child(timeline)
	for unit in model.units:
		var badge := Control.new()
		badge.size = Vector2(94, 61)
		badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(badge)
		var text := label_at("", Vector2.ZERO, Vector2(94, 25), 15, Color.WHITE, badge)
		text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		text.add_theme_color_override("font_outline_color", Color("17251d"))
		text.add_theme_constant_override("outline_size", 5)
		var hp := ProgressBar.new()
		hp.name = "HP"
		hp.position = Vector2(13, 27)
		hp.show_percentage = false
		hp.size = Vector2(68, 6)
		hp.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var hp_background := StyleBoxFlat.new()
		hp_background.bg_color = Color("1c2923")
		hp_background.set_corner_radius_all(2)
		var hp_fill := StyleBoxFlat.new()
		hp_fill.bg_color = Color("88b39a") if unit.side == 0 else Color("c18a75")
		hp_fill.set_corner_radius_all(2)
		hp.add_theme_stylebox_override("background", hp_background)
		hp.add_theme_stylebox_override("fill", hp_fill)
		hp.size = Vector2(68, 6)
		badge.add_child(hp)
		hp.size = Vector2(68, 6)
		var info := label_at("", Vector2(-8, 36), Vector2(110, 22), 14, Color("e4c08a"), badge)
		info.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		info.add_theme_color_override("font_outline_color", Color("17251d"))
		info.add_theme_constant_override("outline_size", 4)
		badges.append(badge)
	panel_at(Vector2(18, 650), Vector2(1244, 135))
	current_name = label_at("", Vector2(36, 661), Vector2(400, 32), 23, Color("d2b47d"))
	status = label_at("", Vector2(36, 698), Vector2(310, 30), 16)
	description = label_at("", Vector2(360, 661), Vector2(870, 28), 18, Color("b4d2bf"))
	command_row = HBoxContainer.new()
	command_row.position = Vector2(360, 699)
	command_row.add_theme_constant_override("separation", 8)
	add_child(command_row)
	event_log = label_at("", Vector2(36, 751), Vector2(1200, 25), 17)
	formation_hint = label_at("", Vector2(25, 155), Vector2(900, 26), 17, Color("f1dfb8"))
	formation_hint.add_theme_color_override("font_outline_color", Color("17251d"))
	formation_hint.add_theme_constant_override("outline_size", 5)
	camera_note = label_at("右鍵拖曳旋轉 · 滾輪縮放 · R 重置", Vector2(25, 612), Vector2(760, 26), 16, Color("eee3cc"))
	camera_note.add_theme_color_override("font_outline_color", Color("17251d"))
	camera_note.add_theme_constant_override("outline_size", 5)
	var utilities := HBoxContainer.new()
	utilities.position = Vector2(786, 595)
	utilities.add_theme_constant_override("separation", 8)
	add_child(utilities)
	if not mission: button("重置演武", reset_battle, 140, utilities)
	return_button = button("認輸返回" if mission else "返回庭院", leave, 180 if mission else 140, utilities)
	support_row = HBoxContainer.new()
	support_row.position = Vector2(360, 595)
	support_row.add_theme_constant_override("separation", 8)
	add_child(support_row)
	reserve_panel = PanelContainer.new()
	reserve_panel.position = Vector2(390, 230)
	reserve_panel.custom_minimum_size = Vector2(500, 320)
	var style := StyleBoxFlat.new()
	style.bg_color = Color("10251e")
	style.border_color = Color("b49a64")
	style.set_border_width_all(2)
	style.content_margin_left = 18
	style.content_margin_right = 18
	style.content_margin_top = 16
	style.content_margin_bottom = 16
	reserve_panel.add_theme_stylebox_override("panel", style)
	add_child(reserve_panel)
	reserve_panel.hide()

func refresh_support() -> void:
	for child in support_row.get_children():
		support_row.remove_child(child)
		child.queue_free()
	var available: bool = not busy and not model.finished() and model.units[model.current()].side == 0
	var heal := button("取消用藥" if heal_mode else "用藥 · %d" % model.herbs, func():
		heal_mode = not heal_mode
		reserve_mode = false
		relay_mode = false
		refresh(), 140, support_row)
	heal.disabled = not available or model.herbs <= 0
	var ready := 0
	for unit in model.reserves:
		if unit.hp > 0: ready += 1
	var replacement := button("取消替補" if reserve_mode else "替補 · %d" % ready, func():
		reserve_mode = not reserve_mode
		replacement_slot = model.current()
		heal_mode = false
		relay_mode = false
		refresh(), 140, support_row)
	replacement.disabled = not available or ready == 0
	for child in reserve_panel.get_children():
		reserve_panel.remove_child(child)
		child.queue_free()
	reserve_panel.visible = reserve_mode and available
	if not reserve_panel.visible: return
	var choices := VBoxContainer.new()
	choices.add_theme_constant_override("separation", 8)
	reserve_panel.add_child(choices)
	var heading := Label.new()
	heading.text = "替換當前行動者 · 消耗一次行動"
	if replacement_slot < 0 or replacement_slot >= 6: replacement_slot = model.current()
	if model.units[replacement_slot].hp <= 0: heading.text = "補入倒下隊友空位 · 消耗當前行動"
	choices.add_child(heading)
	for i in range(model.reserves.size()):
		var unit: Dictionary = model.reserves[i]
		var choice := button("%s · 氣血 %d/%d · 內力 %d" % [unit.name, unit.hp, unit.max_hp, unit.inner], command.bind("replace", i, replacement_slot), 450, choices)
		choice.disabled = not model.can_replace(i, replacement_slot)
	var targets := OptionButton.new()
	targets.custom_minimum_size = Vector2(450, 42)
	targets.add_item("換下當前行動者 · " + model.units[model.current()].name, model.current())
	for unit in model.units:
		if unit.side == 0 and unit.hp <= 0:
			targets.add_item("補入倒下空位 · " + unit.name, unit.id)
	for i in range(targets.item_count):
		if targets.get_item_id(i) == replacement_slot: targets.select(i)
	targets.item_selected.connect(func(index: int):
		replacement_slot = targets.get_item_id(index)
		refresh())
	choices.add_child(targets)
	button("取消", func():
		reserve_mode = false
		refresh(), 450, choices)

func replace_actor(id: int) -> void:
	world.remove_child(actors[id])
	actors[id].queue_free()
	var actor := Actor.new()
	world.add_child(actor)
	actor.configure(model.units[id])
	actor.position = model.position_for(id)
	actors[id] = actor

func refresh() -> void:
	for child in timeline.get_children():
		timeline.remove_child(child)
		child.queue_free()
	var upcoming: Array[int] = model.order(12)
	for i in range(upcoming.size()):
		var unit: Dictionary = model.units[upcoming[i]]
		var chip := Button.new()
		chip.custom_minimum_size = Vector2(93, 44)
		chip.clip_text = true
		chip.text = ("▶ " if i == 0 else "") + unit.name
		chip.add_theme_font_size_override("font_size", 15)
		chip.add_theme_color_override("font_color", Color("b3dac3") if unit.side == 0 else Color("f0b49c"))
		chip.tooltip_text = "%s · 速度 %d · %s" % [unit.name, unit.speed, "我方" if unit.side == 0 else "敵方"]
		timeline.add_child(chip)
	for i in range(actors.size()):
		var unit: Dictionary = model.units[i]
		actors[i].visible = unit.hp > 0
		actors[i].mark(i == model.current(), i == selected)
		if not busy: actors[i].position = model.position_for(i)
	for child in command_row.get_children():
		command_row.remove_child(child)
		child.queue_free()
	var active: int = model.current()
	if active < 0 or model.finished():
		current_name.text = "合練結束" if mission else "演武結束"
		description.text = "我方獲勝" if model.living(1).is_empty() else ("此戰失利 · 返回歇腳後再試" if mission else "此戰失利 · 可重置再試")
		status.text = "返回後結算並保存進度。" if mission else "本次為獨立演武，不影響庭院進度。"
	else:
		var unit: Dictionary = model.units[active]
		current_name.text = ("乘勢 · " if unit.extra else "輪到 · ") + unit.name
		status.text = "氣血 %d  內力 %d  氣勢 %d" % [unit.hp, unit.inner, unit.momentum]
		description.text = "選己方隊友接招" if relay_mode else ("遠擊可指定後排 · 消耗 12 內力" if ranged else "近戰限敵方前排 · 選目標後出招")
		if unit.side == 0:
			button("出招" if not unit.extra else "乘勢追擊", func(): command("ranged" if ranged else "attack"), 142)
			button("破防", func(): command("pierce"), 112)
			button("遠擊 ✓" if ranged else "遠擊", func():
				ranged = not ranged
				relay_mode = false
				heal_mode = false
				reserve_mode = false
				refresh(), 112)
			button("架招", func(): command("guard"), 112)
			button("換位", func(): command("swap"), 112)
			button("接招" if unit.extra else "運功", func():
				if unit.extra:
					relay_mode = true
					heal_mode = false
					reserve_mode = false
					refresh()
				else: command("recover"), 112)
		else:
			description.text = "敵方行動 · " + unit.intent
		for control in command_row.get_children(): control.disabled = busy
	if heal_mode: description.text = "點選受傷的己方場上角色 · 藥包恢復 25 氣血 · 消耗一次行動"
	refresh_support()
	event_log.text = model.log_text
	if mission and not model.finished():
		camera_note.text = "林前合練 · 勝後回告示牌領謝禮 · 認輸按失利結算"
	if mission:
		return_button.text = "返回庭院 · 結算" if model.finished() else "認輸返回"
		return_button.disabled = busy
		if model.finished(): camera_note.text = "合練已結束 · 返回庭院結算並保存進度"
	formation_hint.text = "前後排各三人  ·  金環：當前行動  ·  紅環：選定目標"
	update_badges()

func update_badges() -> void:
	for i in range(badges.size()):
		var point: Vector3 = actors[i].global_position + Vector3(0, 3.0, 0)
		badges[i].visible = actors[i].visible and not camera.is_position_behind(point)
		badges[i].position = camera.unproject_position(point) - Vector2(47, 42)
		var unit: Dictionary = model.units[i]
		var title: Label = badges[i].get_child(0)
		title.text = unit.name + (" · 前" if unit.row == 0 else " · 後")
		var hp: ProgressBar = badges[i].get_child(1)
		hp.value = unit.hp
		var info: Label = badges[i].get_child(2)
		info.text = ("破綻 ×%.2f" % (1.25 + unit.break_hits * 0.15)) if unit.broken else ((unit.intent + " · %d/60" % unit.stagger) if unit.side == 1 else ("乘勢" if unit.extra else ""))

func update_camera() -> void:
	var focus := Vector3(0, 0.65, 0)
	camera.position = focus + Vector3(sin(orbit_yaw) * cos(orbit_pitch), sin(orbit_pitch), cos(orbit_yaw) * cos(orbit_pitch)) * orbit_distance
	camera.look_at(focus)

func reset_camera() -> void:
	orbit_yaw = 0
	orbit_pitch = 0.49
	orbit_distance = 26
	update_camera()

func _process(delta: float) -> void:
	update_badges()
	if auto_enemies and not busy and not model.finished() and model.units[model.current()].side == 1:
		enemy_delay += delta
		if enemy_delay > 0.7:
			enemy_delay = 0
			enemy_turn()
	else: enemy_delay = 0

func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_RIGHT:
			dragging = event.pressed
			accept_event()
		elif event.pressed and event.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
			orbit_distance = clampf(orbit_distance + (-1.5 if event.button_index == MOUSE_BUTTON_WHEEL_UP else 1.5), 23, 39)
			update_camera()
			accept_event()
		elif event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
			pick(event.position)
	elif event is InputEventMouseMotion and dragging:
		orbit_yaw = clampf(orbit_yaw - event.relative.x * 0.004, -0.43, 0.43)
		orbit_pitch = clampf(orbit_pitch + event.relative.y * 0.003, 0.38, 0.80)
		update_camera()
		accept_event()

func _unhandled_key_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_R: reset_camera()

func pick(point: Vector2) -> void:
	if busy or model.finished(): return
	var closest := -1
	var distance := 10000.0
	for i in range(actors.size()):
		if not actors[i].visible: continue
		var top: Vector2 = camera.unproject_position(actors[i].global_position + Vector3(0, 2.4, 0))
		var foot: Vector2 = camera.unproject_position(actors[i].global_position)
		var area := Rect2(Vector2(foot.x - 40, top.y - 5), Vector2(80, foot.y - top.y + 15))
		var candidate := point.distance_squared_to((top + foot) / 2)
		if area.has_point(point) and candidate < distance:
			closest = i
			distance = candidate
	if closest < 0: return
	if heal_mode:
		command("heal", closest)
	elif relay_mode:
		command("relay", closest)
	elif model.units[closest].side == 1:
		selected = closest
		refresh()
	else:
		model.log_text = "%s · %s · 氣血 %d · 內力 %d" % [model.units[closest].name, "前排" if model.units[closest].row == 0 else "後排", model.units[closest].hp, model.units[closest].inner]
		event_log.text = model.log_text

func command(action: String, specified_target := -1, slot := -1) -> void:
	if busy or model.finished() or model.units[model.current()].side != 0: return
	var target := specified_target if specified_target >= 0 else selected
	var id: int = model.current()
	if action == "heal" and not model.can_heal(target):
		model.log_text = "請選擇受傷且仍在場的己方角色，並確認還有藥包。"
		refresh()
		return
	if action == "replace" and not model.can_replace(target, slot): return
	if action == "relay" and (not model.units[id].extra or target == id or model.units[target].side != 0 or model.units[target].hp <= 0):
		model.log_text = "請點選另一名仍在場的己方隊友接招。"
		event_log.text = model.log_text
		return
	if action in ["attack", "pierce", "ranged"]:
		if target not in model.legal_targets(id, action == "ranged") or (action != "attack" and model.units[id].inner < 12):
			model.log_text = "目前不能命中此目標；後排需遠擊，且需足夠內力。"
			refresh()
			return
	if animations:
		busy = true
		refresh()
		if action in ["attack", "pierce", "ranged"]:
			actors[id].set_pose(1)
			if action != "ranged":
				var destination: Vector3 = model.position_for(target) + Vector3(-1.65, 0, 0)
				var approach := create_tween()
				approach.tween_property(actors[id], "position", destination, 0.23).set_trans(Tween.TRANS_QUAD)
				await approach.finished
			actors[target].set_pose(3)
			await get_tree().create_timer(0.10).timeout
		else:
			actors[id].set_pose(2 if action == "guard" else 4)
			await get_tree().create_timer(0.18).timeout
	var applied: bool = model.act(action, target, slot)
	if applied and action == "replace": replace_actor(slot if slot >= 0 else id)
	if animations:
		var returning := create_tween().set_parallel(true)
		for i in range(actors.size()): returning.tween_property(actors[i], "position", model.position_for(i), 0.23)
		await returning.finished
		for actor in actors: actor.set_pose(0)
	busy = false
	relay_mode = false
	heal_mode = false
	reserve_mode = false
	if applied and model.units[selected].hp <= 0:
		var targets: Array = model.legal_targets(model.current(), ranged) if not model.finished() else []
		if not targets.is_empty(): selected = targets[0]
	refresh()

func enemy_turn() -> void:
	if busy or model.finished() or model.units[model.current()].side != 1: return
	var id: int = model.current()
	busy = true
	refresh()
	if animations:
		actors[id].set_pose(1 if model.units[id].intent != "架招" else 2)
		await get_tree().create_timer(0.36).timeout
	model.enemy_step()
	actors[id].set_pose(0)
	busy = false
	refresh()

func reset_battle() -> void:
	if busy or mission: return
	model = Model.new()
	for i in range(actors.size()): replace_actor(i)
	selected = 6
	ranged = false
	relay_mode = false
	heal_mode = false
	reserve_mode = false
	refresh()

func leave() -> void:
	if busy: return
	if mission:
		if is_instance_valid(game): game.finish_team_battle(self)
		return
	if is_instance_valid(game): game.close_overlay()
	else: get_tree().change_scene_to_file("res://street.tscn")
