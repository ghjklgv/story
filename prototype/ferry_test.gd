extends SceneTree
const Maps = preload("res://world_maps.gd")
var failures := 0
var screenshots := false

func _initialize() -> void:
	screenshots = "--screenshots" in OS.get_cmdline_user_args()
	call_deferred("run")

func check(value: bool, message: String) -> void:
	if not value:
		failures += 1
		push_error(message)

func capture(name: String) -> void:
	if not screenshots: return
	for i in range(4):
		await process_frame
		await RenderingServer.frame_post_draw
	DirAccess.make_dir_recursive_absolute("res://artifacts/ferry")
	root.get_texture().get_image().save_png("res://artifacts/ferry/" + name + ".png")

func run() -> void:
	var session = root.get_node("GameSession")
	var path := "user://ferry_test_save.json"
	var existed := FileAccess.file_exists(path)
	var original := FileAccess.get_file_as_bytes(path) if existed else PackedByteArray()
	session.save_override = path
	var game = load("res://street.tscn").instantiate()
	game.navigate = false
	root.add_child(game)
	await process_frame
	game.set_process(false)
	var inn_position: Vector2 = game.player
	var money: int = game.data.money
	var minutes: int = game.data.minutes
	game.interact("exit")
	game.travel_to("ferry")
	check(game.map_id == "ferry" and game.mode == "world" and game.walkable(game.player), "Cannot enter ferry before completing quests")
	check(game.data.money == money and game.data.minutes == minutes + 5, "Travel did not share state/spend five minutes")
	check(not game.npc_actors.hostess.visible and not game.npc_actors.blade.visible and game.quest_target() == "return", "Ferry retained inn actors/objective")
	check(not game.walkable(Vector2(800, 200)) and not game.walkable(Vector2(550, 350)), "Water/cargo permits movement")
	await capture("01-arrival")
	# Every interactable must have a connected route, outside water and obstacles.
	for key in game.points:
		check(game.walkable(game.points[key]), "Interaction outside floor: " + key)
		game.set_destination(game.points[key])
		check(game.path.size() > 0, "Unreachable interactable: " + key)
		for point in game.path: check(game.walkable(point), "Route crosses water/cargo: " + key)
	game.set_destination(game.points.herb, "herb")
	for i in range(500):
		if game.mode != "world": break
		game._process(1.0 / 30.0)
	check(game.mode == "sheet" and game.player.distance_to(game.points.herb) < 75, "Click-to-interact did not reach herbs")
	game.data.herbs = 99
	game.collect_ferry("herb")
	check(game.data.ferry_herb == 0 and game.data.herbs == 99, "Full bag consumed pickup")
	game.data.herbs = 1
	game.collect_ferry("herb")
	check(game.data.ferry_herb == 1 and game.data.herbs == 2, "Herb pickup failed")
	game.interact("herb")
	game.collect_ferry("herb")
	check(game.data.herbs == 2, "Herb pickup repeated")
	game.close_overlay()
	game.interact("cargo")
	await capture("02-cargo")
	game.collect_ferry("cargo")
	check(game.data.ferry_cargo == 1 and game.data.money == money + 30, "Cargo reward failed")
	game.interact("cargo")
	game.collect_ferry("cargo")
	check(game.data.money == money + 30, "Cargo reward repeated")
	game.close_overlay()
	game.interact("boat")
	game.complete_journey()
	check(game.data.completed == 0, "Early ferry visit bypasses ending gates")
	game.close_overlay()
	game.start_battle()
	game.start_team_battle()
	check(game.mode == "world", "Ferry starts inn-only combat")
	var ferry_position: Vector2 = game.player
	game.travel_to("inn")
	check(game.player == inn_position and game.npc_actors.hostess.visible, "Return did not restore inn position/actors")
	game.save_game()
	game.travel_to("ferry")
	check(game.player == ferry_position, "Revisit reset ferry position")
	var saved: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(path))
	var expected: Dictionary = game.data.duplicate(true)
	game.data.money = 0
	game.apply_map("inn", inn_position)
	check(game.load_game() and game.map_id == "ferry" and game.player == ferry_position and game.data == expected, "Cross-map save restore failed")
	game.interact("cargo")
	game.collect_ferry("cargo")
	check(game.data == expected, "Reload permitted repeat reward")
	game.close_overlay()
	var validator = load("res://street.gd").new()
	check(validator.valid_save(saved), "Title validation depends on active map")
	var invalid: Dictionary = saved.duplicate(true)
	invalid.location = "unknown"
	check(not validator.valid_save(invalid), "Unknown map accepted")
	invalid = saved.duplicate(true)
	invalid.position = [800, 200]
	check(not validator.valid_save(invalid), "Water save accepted")
	invalid = saved.duplicate(true)
	invalid.locations.inn = [200, 180]
	check(not validator.valid_save(invalid), "Invalid inactive-map return point accepted")
	invalid = saved.duplicate(true)
	invalid.state.ferry_herb = 2
	check(not validator.valid_save(invalid), "Invalid pickup flag accepted")
	# v3 always migrates to inn, even if loaded from an active ferry map.
	var legacy: Dictionary = saved.duplicate(true)
	legacy.version = 3
	legacy.position = [610, 535]
	legacy.erase("location")
	legacy.erase("locations")
	legacy.state.erase("ferry_herb")
	legacy.state.erase("ferry_cargo")
	check(game.valid_save(legacy), "Old inn save rejected while at ferry")
	var file := FileAccess.open(path, FileAccess.WRITE)
	file.store_string(JSON.stringify(legacy))
	file.close()
	game.load_game()
	check(game.map_id == "inn" and game.player == Vector2(610, 535) and game.data.ferry_cargo == 0, "v3 map migration failed")
	game.data.quest = 3
	game.data.duels = 1
	game.data.wins = 1
	game.data.team_quest = 3
	game.data.team_battles = 1
	game.data.team_wins = 1
	game.show_sheet("起行", "")
	game.complete_journey()
	check(game.data.completed == 0, "Can depart while still in inn")
	game.travel_to("ferry")
	game.set_destination(game.points.boat, "boat")
	for i in range(500):
		if game.mode != "world": break
		game._process(1.0 / 30.0)
	check(game.mode == "sheet", "Cannot walk to departure point")
	await capture("03-boarding")
	game.complete_journey()
	check(game.data.completed == 1 and game.map_id == "ferry", "Ferry ending did not complete")
	game.close_overlay()
	await capture("04-pier")
	validator.free()
	game.queue_free()
	await process_frame
	if existed:
		file = FileAccess.open(path, FileAccess.WRITE)
		file.store_buffer(original)
		file.close()
	else: DirAccess.remove_absolute(path)
	print("FERRY: two-way travel; all routes/water/cargo; click interaction; pickup/reward once/cap; shared state; v4 map save/return points; v3 migration; ending gates/boarding. Failures: %d" % failures)
	quit(1 if failures else 0)
