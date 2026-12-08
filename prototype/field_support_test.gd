extends SceneTree
const Model = preload("res://field_model.gd")
var failures := 0
var screenshots := false

func _initialize() -> void:
	screenshots = "--screenshots" in OS.get_cmdline_user_args()
	call_deferred("run")

func check(value: bool, message: String) -> void:
	if not value:
		failures += 1
		push_error(message)

func turn_for(model, id: int) -> void:
	for unit in model.units: unit.at = model.tick + 0.08 + unit.id * 0.08
	model.units[id].at = model.tick

func capture(name: String) -> void:
	if not screenshots: return
	for i in range(4):
		await process_frame
		await RenderingServer.frame_post_draw
	DirAccess.make_dir_recursive_absolute("res://artifacts/field-support")
	root.get_texture().get_image().save_png("res://artifacts/field-support/" + name + ".png")

func run() -> void:
	var model = Model.new()
	for target in [-1, 12, 6, 0]:
		check(not model.act("heal", target), "Invalid medicine target accepted")
	check(model.actions == 0 and model.herbs == 2, "Invalid medicine spent resources")
	model.units[2].hp = 91
	check(model.act("heal", 2) and model.units[2].hp == 100 and model.herbs == 1 and model.actions == 1, "Medicine cap/cost/turn failed")
	turn_for(model, 6)
	model.units[0].hp = 40
	check(not model.act("heal", 0) and not model.act("replace", 0), "Enemy can consume player supplies/reserves")
	turn_for(model, 0)
	model.units[1].hp = 0
	check(not model.act("heal", 1), "Medicine revives defeated ally")
	model.herbs = 0
	check(not model.act("heal", 0), "Empty inventory permits medicine")
	model.herbs = 1
	check(model.act("heal", 0) and model.units[0].hp == 65 and model.herbs == 0, "Self healing failed")
	turn_for(model, 0)
	model.units[0].inner = 17
	model.units[0].momentum = 25
	model.units[0].extra = true
	var actions: int = model.actions
	check(not model.act("replace", -1) and not model.act("replace", 4), "Invalid reserve index accepted")
	model.reserves[0].hp = 0
	check(not model.act("replace", 0) and model.actions == actions, "Defeated reserve accepted/spent turn")
	model.reserves[0].hp = 73
	check(model.act("replace", 0), "Replacement failed")
	check(model.units.size() == 12 and model.reserves.size() == 4 and model.living(0).size() == 5, "Replacement changed capacity")
	check(model.units[0].name == "候補一" and model.units[0].row == 0 and model.units[0].lane == 0 and model.units[0].hp == 73, "Incoming reserve lost resources/position")
	check(model.hero_state().hp == 65 and model.hero_state().inner == 17 and model.hero_state().id == -1, "Benched hero identity/resources lost")
	check(not model.units[0].extra and model.units[0].at > model.tick and model.actions == actions + 1, "Replacement granted extra/free turn")
	turn_for(model, 0)
	check(model.act("replace", 0) and model.units[0].hero and model.units[0].hp == 65 and model.units[0].momentum == 25, "Returning hero reset state")
	check(model.reserves[0].hp == 73, "Benching reset reserve damage")
	# A living ally spends their own action to replace a fallen ally.
	model = Model.new()
	model.units[0].hp = 0
	turn_for(model, 1)
	check(not model.act("replace", 0, 2) and not model.act("replace", 0, 6) and not model.act("replace", 0, -2), "Can replace other living ally/enemy/invalid slot")
	check(model.actions == 0, "Rejected reinforcement spent action")
	check(model.act("replace", 0, 0) and model.actions == 1, "Fallen reinforcement failed")
	check(model.living(0).size() == 6 and model.units[0].name == "候補一" and model.units[1].at > model.tick and model.units[0].at > model.tick, "Reinforcement skipped cost or gained instant turn")
	check(model.hero_state().hp == 0 and model.hero_state().id == -1 and not model.can_replace(0), "Fallen hero revived in reserves")
	check(not model.act("replace", 0, 0) and model.actions == 1, "Repeated reinforcement accepted")
	model = Model.new()
	for i in range(3): model.units[i].hp = 0
	model.advance(model.units[6])
	turn_for(model, 3)
	check(model.act("replace", 0, 0) and model.units[0].row == 1, "Reinforcement overlaps promoted front row")
	var occupied: Array[Vector2i] = []
	for unit in model.living(0):
		var position := Vector2i(unit.row, unit.lane)
		check(position not in occupied, "Living allies share formation slot")
		occupied.append(position)
	for unit in model.units:
		if unit.side == 0: unit.hp = 0
	check(model.finished() and not model.act("replace", 1, 0), "Full wipe incorrectly allows reinforcement without an actor")
	var game = load("res://street.tscn").instantiate()
	root.add_child(game)
	await process_frame
	var progress: Dictionary = game.data.duplicate(true)
	game.show_battlefield()
	var field = game.overlay.get_child(game.overlay.get_child_count() - 1)
	field.auto_enemies = false
	field.model.units[0].hp = 50
	field.refresh()
	field.support_row.get_child(0).pressed.emit()
	check(field.heal_mode, "Medicine UI did not enter selection")
	await capture("01-heal-target")
	var mouse := InputEventMouseButton.new()
	mouse.button_index = MOUSE_BUTTON_LEFT
	mouse.position = field.camera.unproject_position(field.actors[0].position + Vector3(0, 1.2, 0))
	mouse.global_position = mouse.position
	mouse.pressed = true
	root.push_input(mouse, true)
	await process_frame
	check(field.busy, "Mouse healing did not lock animation input")
	field.command("heal", 0)
	field.command("replace", 0)
	await create_timer(0.65).timeout
	check(not field.busy and field.model.units[0].hp == 75 and field.model.herbs == 1 and field.model.actions == 1, "Repeated support input spent twice")
	turn_for(field.model, 0)
	field.refresh()
	field.support_row.get_child(1).pressed.emit()
	check(field.reserve_panel.visible, "Reserve selector did not open")
	await capture("02-reserves")
	var old_actor = field.actors[0]
	field.reserve_panel.get_child(0).get_child(1).pressed.emit()
	check(field.busy, "Replacement did not lock animation input")
	await create_timer(0.65).timeout
	check(field.actors[0] != old_actor and field.model.units[0].name == "候補一" and field.badges[0].get_child(0).text.contains("候補一"), "Replacement did not update sprite/name")
	check(not field.reserve_panel.visible and field.model.hero_state().hp == 75, "Reserve selector did not close/hero state lost")
	await capture("03-replacement")
	field.reset_battle()
	check(field.model.herbs == 2 and field.model.units[0].hero and field.actors[0].frames.size() == 6, "Reset did not restore supplies/actors")
	field.model.units[0].hp = 0
	turn_for(field.model, 1)
	field.refresh()
	field.support_row.get_child(1).pressed.emit()
	var targets: OptionButton = field.reserve_panel.get_child(0).get_child(5)
	check(targets.item_count == 2 and targets.get_item_id(1) == 0, "UI missing fallen target")
	targets.select(1)
	targets.item_selected.emit(1)
	check(field.replacement_slot == 0, "UI selected wrong reinforcement slot")
	await capture("04-fallen-target")
	field.reserve_panel.get_child(0).get_child(1).pressed.emit()
	check(field.busy, "Reinforcement did not lock input")
	field.command("replace", 1, 0)
	await create_timer(0.65).timeout
	check(field.model.actions == 1 and field.actors[0].visible and field.model.units[0].name == "候補一" and field.model.hero_state().hp == 0, "UI reinforcement did not replace fallen sprite once")
	check(field.model.reserves[0].hp == 0 and field.model.units[1].name == "渡口刀客", "UI reinforcement replaced the acting ally instead")
	await capture("05-reinforced")
	field.leave()
	check(game.data == progress, "Independent support actions altered exploration progress")
	game.queue_free()
	await process_frame
	print("FIELD SUPPORT: medicine; reserves/state/schedule; fallen reinforcement/cost/promotion/full wipe; target selector; mouse/input lock; actor replacement/reset; independent progress. Failures: %d" % failures)
	quit(1 if failures else 0)
