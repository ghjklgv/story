extends SceneTree
const Model = preload("res://field_model.gd")
var failures := 0
var screenshots := false

func _initialize() -> void:
	screenshots = "--screenshots" in OS.get_cmdline_user_args()
	call_deferred("run")

func check(value: bool, text: String) -> void:
	if not value:
		failures += 1
		push_error(text)

func capture(name: String) -> void:
	if not screenshots: return
	for i in range(3):
		await process_frame
		await RenderingServer.frame_post_draw
	DirAccess.make_dir_recursive_absolute("res://artifacts/battlefield")
	root.get_texture().get_image().save_png("res://artifacts/battlefield/" + name + ".png")

func preview_frame(index: int) -> void:
	if not screenshots: return
	await process_frame
	await RenderingServer.frame_post_draw
	DirAccess.make_dir_recursive_absolute("res://artifacts/battlefield/frames")
	var image := root.get_texture().get_image()
	image.resize(640, 400, Image.INTERPOLATE_LANCZOS)
	image.save_png("res://artifacts/battlefield/frames/%02d.png" % index)

func run() -> void:
	var model = Model.new()
	check(model.living(0).size() == 6 and model.living(1).size() == 6 and model.reserves.size() == 4, "Wrong party capacity")
	check(model.order().size() == 12 and model.current() == 0, "Missing action timeline")
	for side in [0, 1]:
		for row in [0, 1]:
			var count := 0
			for unit in model.living(side):
				if unit.row == row: count += 1
			check(count == 3, "Formation not three per row")
	check(model.legal_targets(0) == [6, 7, 8], "Melee can hit protected rear")
	check(model.legal_targets(0, true).size() == 6, "Ranged cannot reach rear")
	check(not model.act("attack", 9) and model.actions == 0, "Illegal target consumed action")
	model.units[6].stagger = 40
	check(model.act("attack", 6) and model.units[6].broken and model.units[0].extra and model.current() == 0, "Break did not grant extra action")
	check(model.act("relay", 1) and model.current() == 1 and model.units[1].extra, "Relay did not hand off action")
	check(model.act("attack", 6) and model.units[6].break_hits == 1 and not model.units[1].extra, "Follow-up failed")
	model = Model.new()
	model.units[6].stagger = 30
	model.act("guard")
	model.enemy_step()
	check(model.units[6].broken and model.units[0].extra and model.current() == 0, "Defensive counter did not grant momentum action")
	model = Model.new()
	check(model.act("swap") and model.units[0].row == 1 and model.units[3].row == 0, "Swap did not exchange ranks")
	model = Model.new()
	for id in [6, 7, 8]: model.units[id].hp = 0
	model.advance(model.units[0])
	check(model.units[9].row == 0 and model.units[10].row == 0 and model.units[11].row == 0, "Rear did not promote")
	check(6 not in model.order(), "Dead unit remained on timeline")
	model = Model.new()
	for i in range(180):
		if model.finished(): break
		if model.units[model.current()].side == 1: model.enemy_step()
		else:
			var target: int = model.legal_targets(model.current())[0]
			check(model.act("attack", target), "Simulation rejected legal attack")
	check(model.finished(), "Simulation cannot reach conclusion")
	var game = load("res://street.tscn").instantiate()
	root.add_child(game)
	await process_frame
	var progress: Dictionary = game.data.duplicate(true)
	var location: Vector2 = game.player
	game.show_battlefield()
	var field = game.overlay.get_child(game.overlay.get_child_count() - 1)
	field.auto_enemies = false
	check(field.actors.size() == 12 and field.viewport.own_world_3d, "Missing real 3D battlefield/actors")
	for i in range(12):
		var foot: Vector2 = field.camera.unproject_position(field.actors[i].position)
		var head: Vector2 = field.camera.unproject_position(field.actors[i].position + Vector3(0, 2.4, 0))
		check(foot.x > 50 and foot.x < 1230 and head.y > 145 and foot.y < 635, "Default camera clips formation %d: %s %s" % [i, head, foot])
		check(field.badges[i].get_child(1).size.y <= 8, "Health bar obscures the actor")
	await capture("01-formation")
	if screenshots:
		for i in range(20):
			field.orbit_yaw = sin(float(i) / 20.0 * TAU) * 0.22
			field.orbit_pitch = 0.54 + cos(float(i) / 20.0 * TAU) * 0.035
			field.update_camera()
			await preview_frame(i)
	field.orbit_yaw = 0.30
	field.orbit_pitch = 0.64
	field.update_camera()
	await capture("02-orbit")
	field.reset_camera()
	var mouse := InputEventMouseButton.new()
	mouse.button_index = MOUSE_BUTTON_LEFT
	mouse.position = field.camera.unproject_position(field.actors[7].position + Vector3(0, 1.2, 0))
	mouse.global_position = mouse.position
	mouse.pressed = true
	root.push_input(mouse, true)
	await process_frame
	mouse = mouse.duplicate()
	mouse.pressed = false
	root.push_input(mouse, true)
	check(field.selected == 7, "Screen selection did not select intended target")
	var right := InputEventMouseButton.new()
	right.button_index = MOUSE_BUTTON_RIGHT
	right.position = Vector2(640, 470)
	right.global_position = right.position
	right.pressed = true
	root.push_input(right, true)
	var motion := InputEventMouseMotion.new()
	motion.position = Vector2(680, 480)
	motion.global_position = motion.position
	motion.relative = Vector2(40, 10)
	root.push_input(motion, true)
	check(absf(field.orbit_yaw) > 0.01, "Right-drag did not rotate camera")
	right = right.duplicate()
	right.pressed = false
	root.push_input(right, true)
	field.reset_camera()
	field.selected = 6
	field.command("attack")
	check(field.busy, "Animated command did not lock input")
	field.command("attack")
	await create_timer(1.0).timeout
	check(not field.busy and field.model.actions == 1 and field.model.units[6].hp == 80, "Duplicate action during animation")
	await capture("03-action")
	field.animations = false
	field.enemy_turn()
	check(field.model.actions == 2, "Enemy turn did not resolve")
	field.reset_battle()
	check(field.model.actions == 0 and field.model.living(0).size() == 6, "Reset failed")
	field.leave()
	check(game.mode == "world" and game.data == progress and game.player == location, "Battlefield altered exploration save")
	print("BATTLEFIELD: 6v6/4 reserves; rows; timeline; targeting; break/extra/relay; swaps; promotion; conclusion; real 3D scene/camera; picking; animation input lock; enemy turn; reset; return. Failures: %d" % failures)
	game.queue_free()
	await process_frame
	quit(1 if failures else 0)
