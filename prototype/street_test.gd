extends SceneTree

var failures := 0
var screenshots := false

func check(condition: bool, message: String) -> void:
	if not condition:
		failures += 1
		push_error(message)

func _initialize() -> void:
	screenshots = "--screenshots" in OS.get_cmdline_user_args()
	call_deferred("run")

func capture(name: String) -> void:
	if not screenshots:
		return
	for i in range(5):
		await process_frame
		await RenderingServer.frame_post_draw
	DirAccess.make_dir_recursive_absolute("res://artifacts/street")
	root.get_texture().get_image().save_png("res://artifacts/street/" + name + ".png")

func run() -> void:
	var scene = load("res://street.tscn").instantiate()
	if scene == null:
		quit(1)
		return
	root.add_child(scene)
	await process_frame
	scene.battle_animations = false
	scene.process_mode = Node.PROCESS_MODE_DISABLED
	check(scene.mode == "world" and scene.walkable(scene.player), "Invalid initial state")
	for actor in [scene.player_actor, scene.npc_actors.hostess, scene.npc_actors.blade]:
		check(actor.frames.size() == 4, "Missing four-direction actor frames")
		for frame in actor.frames:
			check(frame.get_width() > 10 and frame.get_height() > 10, "Empty sprite frame")
	check(not scene.walkable(Vector2(250, 180)), "Inn roof should block movement")
	check(not scene.walkable(Vector2(1100, 666)), "Stone bench should block movement")
	for name in ["hostess", "bladefighter", "investigator"]:
		var texture: Texture2D = load("res://art/street-v1/" + name + ".png")
		var image := texture.get_image()
		check(image != null and not image.is_empty(), "Missing portrait " + name)
		if image != null and not image.is_empty():
			check(image.get_pixel(0, 0).a < 0.01, "Portrait background is not transparent " + name)
	await capture("01-courtyard")
	# Check actual generated route steps against the walkable terrain.
	scene.set_destination(scene.points.hostess, "hostess")
	check(scene.path.size() > 0, "Click path was not generated")
	for point in scene.path:
		check(scene.walkable(point), "Path crosses blocked terrain")
	for i in range(300):
		if scene.mode != "world":
			break
		scene._process(1.0 / 30.0)
	check(scene.mode == "dialogue" and scene.speaker == "hostess", "Click-to-talk did not reach hostess")
	check(not scene.minimap_panel.visible and not scene.quest_panel.visible, "Dialogue did not clear HUD overlap")
	await capture("02-dialogue")
	scene.choose_dialogue("accept")
	check(scene.data.quest == 1 and scene.data.host_aff == 2, "Quest not accepted")
	scene.close_overlay()
	scene.set_destination(scene.points.blade, "blade")
	for i in range(300):
		if scene.mode != "world":
			break
		scene._process(1.0 / 30.0)
	check(scene.mode == "dialogue" and scene.speaker == "blade", "Click-to-talk did not reach bladefighter")
	scene.choose_dialogue("deliver")
	check(scene.data.quest == 2 and scene.data.blade_aff == 3, "Letter not delivered")
	scene.close_overlay()
	scene.interact("hostess")
	scene.choose_dialogue("report")
	check(scene.data.quest == 3 and scene.data.money == 200, "Quest completion/reward incorrect")
	scene.choose_dialogue("report")
	check(scene.data.money == 200, "Duplicate quest reward")
	scene.close_overlay()
	check(scene.quest_target() == "blade", "Next objective did not point to duel")
	scene.start_battle()
	scene.battle_action("guard")
	check(scene.opening and scene.momentum == 3, "Counter did not create opening")
	await capture("03-duel")
	for i in range(30):
		if scene.mode != "battle":
			break
		scene.battle_action("follow" if scene.opening else ["guard", "feint", "attack"][scene.turn % 3])
	check(scene.last_battle_won and scene.data.duels == 1 and scene.data.wins == 1, "Victory did not settle")
	scene.close_overlay()
	scene.start_battle()
	scene.battle_hp = 8
	scene.battle_action("feint")
	check(not scene.last_battle_won and scene.data.duels == 2 and scene.data.hp == 15, "Defeat did not settle safely")
	scene.close_overlay()
	scene.data.hp = 50
	scene.start_battle()
	scene.battle_action("heal")
	check(scene.data.herbs == 1 and scene.battle_hp == 69, "Battle healing failed")
	scene.finish_battle(false)
	check(scene.data.duels == 3, "Surrender did not settle")
	scene.close_overlay()
	var before_money: int = scene.data.money
	scene.choose_dialogue("rest")
	check(scene.data.money == before_money - 20 and scene.data.hp == 100, "Rest did not charge/heal")
	scene.close_overlay()
	scene.data.money = 0
	scene.data.hp = 42
	scene.choose_dialogue("rest")
	check(scene.data.money == 0 and scene.data.hp == 42, "Rest without money changed state")
	scene.close_overlay()
	scene.data.money = 180
	scene.show_inventory()
	await capture("04-inventory")
	scene.close_overlay()
	scene.show_character()
	await capture("05-character")
	scene.close_overlay()
	# Protect existing player saves during write/read and corrupt-file checks.
	var save_path: String = scene.SAVE_PATH
	var existed := FileAccess.file_exists(save_path)
	var original := FileAccess.get_file_as_bytes(save_path) if existed else PackedByteArray()
	scene.save_game()
	scene.data.money += 7
	scene.save_game()
	var expected: Dictionary = scene.data.duplicate(true)
	var expected_point: Vector2 = scene.player
	scene.data.money = 1
	scene.player = Vector2(610, 550)
	scene.load_game()
	check(scene.data == expected and scene.player == expected_point, "Save overwrite/restore failed")
	var bad := {"version": 1, "state": expected.duplicate(true), "position": [610, 535]}
	bad.state.quest = 9
	check(not scene.valid_save(bad), "Invalid quest accepted")
	bad.state.quest = 3
	bad.position = [250, 180]
	check(not scene.valid_save(bad), "Save inside building accepted")
	bad.position = ["bad", 0]
	check(not scene.valid_save(bad), "Invalid coordinates accepted")
	var broken := FileAccess.open(save_path, FileAccess.WRITE)
	broken.store_string("broken save")
	broken.close()
	scene.load_game()
	check(scene.data == expected, "Corrupt save changed live progress")
	if existed:
		var restored := FileAccess.open(save_path, FileAccess.WRITE)
		restored.store_buffer(original)
		restored.close()
	else:
		DirAccess.remove_absolute(save_path)
	scene.pass_time(1440)
	check(scene.data.day == expected.day + 1, "Day rollover failed")
	print("STREET: terrain/pathfinding/click-to-talk; quest accept/delivery/reward-once; battle counter/follow/victory/defeat/heal/surrender; rest; inventory; character; transparent portraits; save/load/corrupt data. Failures: %d" % failures)
	scene.queue_free()
	await process_frame
	quit(1 if failures else 0)
