extends SceneTree
var failures := 0
var screenshots := false
var backups: Dictionary = {}

func _initialize() -> void:
	screenshots = "--screenshots" in OS.get_cmdline_user_args()
	call_deferred("run")

func check(value: bool, message: String) -> void:
	if not value:
		failures += 1
		push_error(message)

func protect(path: String) -> void:
	backups[path] = FileAccess.get_file_as_bytes(path) if FileAccess.file_exists(path) else null

func restore() -> void:
	for path in backups:
		if backups[path] == null: DirAccess.remove_absolute(path)
		else:
			var file := FileAccess.open(path, FileAccess.WRITE)
			file.store_buffer(backups[path])
			file.close()

func press(parent: Node, text: String) -> void:
	for child in parent.get_children():
		if child is Button and child.text == text:
			child.pressed.emit()
			return
	check(false, "Missing button: " + text)

func capture(name: String) -> void:
	if not screenshots: return
	for i in range(4):
		await process_frame
		await RenderingServer.frame_post_draw
	DirAccess.make_dir_recursive_absolute("res://artifacts/journey")
	root.get_texture().get_image().save_png("res://artifacts/journey/" + name + ".png")

func run() -> void:
	var session = root.get_node("GameSession")
	var paths := ["user://journey_test_profile.json", "user://journey_test_save.json", "user://journey_test_legacy.json"]
	for path in paths:
		protect(path)
		protect(path + ".tmp")
		DirAccess.remove_absolute(path)
	session.profile_path = paths[0]
	session.save_override = paths[1]
	session.last_name = ""
	session.player_name = ""
	session.update_volume(0)
	var title = load("res://title.tscn").instantiate()
	title.navigate = false
	title.legacy_path = paths[2]
	root.add_child(title)
	await process_frame
	check(title.page == "login", "Game does not start at login")
	await capture("01-login")
	title.name_input.text = "   "
	title.submit_login()
	check(title.page == "login" and session.player_name.is_empty(), "Empty login accepted")
	check(not session.valid_name("甲\n乙") and not session.valid_name("一二三四五六七八九十一二三"), "Invalid names accepted")
	title.name_input.text = "鄭知遠"
	title.submit_login()
	check(title.page == "home" and title.continue_button.disabled, "New profile does not show empty menu")
	check(FileAccess.file_exists(paths[0]), "Login was not remembered")
	await capture("02-menu")
	title.show_settings()
	var volume: HSlider = title.content.get_node("Volume")
	volume.value = 0.25
	press(title.content, "儲存設定並返回")
	var prefs: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(paths[0]))
	check(is_equal_approx(float(prefs.sound_volume), 0.25), "Settings not saved")
	session.update_volume(0)
	title.show_help()
	await capture("03-guide")
	title.return_home()
	title.request_new_game()
	check(session.launch_request == "new", "New game did not request launch")
	title.hide()
	var game = load("res://street.tscn").instantiate()
	game.navigate = false
	root.add_child(game)
	await process_frame
	game.set_process(false)
	game.battle_animations = false
	check(game.managed_journey and game.mode == "sheet" and game.player_name == "鄭知遠", "New journey did not load introduction/profile")
	check(FileAccess.file_exists(paths[1]) and not game.ready_to_depart(), "New journey was not saved/gated")
	await capture("04-arrival")
	game.complete_journey()
	check(game.data.completed == 0, "Ending can be reached before objectives")
	game.close_overlay()
	game.interact("hostess")
	game.choose_dialogue("accept")
	game.close_overlay()
	game.interact("blade")
	game.choose_dialogue("deliver")
	game.close_overlay()
	game.interact("hostess")
	game.choose_dialogue("report")
	game.close_overlay()
	check(game.data.quest == 3 and game.quest_target() == "blade", "Letter flow/next objective failed")
	var auto_saved: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(paths[1]))
	check(auto_saved.version == 4 and auto_saved.state.quest == 3, "Dialogue completion did not auto save")
	game.start_battle()
	for i in range(30):
		if game.mode != "battle": break
		game.battle_action("follow" if game.opening else ["guard", "feint", "attack"][game.turn % 3])
	check(game.data.wins == 1, "Actual duel did not reach victory")
	game.close_overlay()
	check(game.quest_target() == "board", "Duel did not guide to team quest")
	# The recovery loop must remain usable without money or medicine.
	game.data.money = 0
	game.data.hp = 15
	game.data.inner = 0
	game.data.herbs = 0
	game.show_inventory()
	press(game.content, "靜坐調息 · 兩個時辰")
	check(game.data.hp == 65 and game.data.inner == 30 and game.data.money == 0, "Free recovery deadlocks poor player")
	game.show_inventory()
	game.meditate()
	check(game.data.hp == 100 and game.data.inner == 60, "Recovery did not cap resources")
	game.data.money = 30
	game.show_inventory()
	press(game.content, "添購藥包 · 15 文")
	check(game.data.money == 15 and game.data.herbs == 1, "Medicine purchase incorrect")
	game.close_overlay()
	game.interact("board")
	game.accept_team_quest()
	game.interact("exit")
	press(game.content, "與同伴前往合練")
	var field = game.field_view
	field.auto_enemies = false
	check(field.model.units[0].name == game.player_name, "Team battle lost profile name")
	for i in range(800):
		if field.model.finished(): break
		var actor: int = field.model.current()
		if field.model.units[actor].side == 1: field.enemy_turn()
		else:
			var targets: Array[int] = field.model.legal_targets(actor)
			var target: int = targets[0]
			for id in targets:
				if field.model.units[id].hp < field.model.units[target].hp: target = id
			field.command("pierce" if field.model.units[target].intent == "架招" and field.model.units[actor].inner >= 12 else "attack", target)
	check(field.model.finished() and field.model.living(1).is_empty(), "Initial game cannot win team battle")
	field.leave()
	game.interact("board")
	game.claim_team_reward()
	check(game.ready_to_depart(), "Completed objectives do not unlock departure")
	game.interact("exit")
	press(game.content, "前往河畔渡口")
	game.interact("boat")
	await capture("05-departure")
	press(game.content, "登船 · 完成初探篇")
	check(game.data.completed == 1, "Ending did not complete/save")
	await capture("06-ending")
	var finished: Dictionary = game.data.duplicate(true)
	game.complete_journey()
	check(game.data == finished, "Repeated ending gave rewards")
	game.return_to_title()
	game.queue_free()
	await process_frame
	title.show()
	title.show_home()
	check(not title.continue_button.disabled and title.status.text.contains("已完成"), "Title cannot resume completed journey")
	await capture("07-completed-menu")
	title.request_new_game()
	check(title.page == "confirm_new", "Restart overwrites existing save without confirmation")
	press(title.content, "保留進度 · 返回")
	check(title.read_slot().state.completed == 1, "Cancel restart changed save")
	title.enter_game("continue")
	title.hide()
	game = load("res://street.tscn").instantiate()
	game.navigate = false
	root.add_child(game)
	await process_frame
	game.set_process(false)
	check(game.mode == "world" and game.data == finished and game.player_name == "鄭知遠", "Resume did not restore full journey")
	check(game.map_id == "ferry", "Resume did not restore ferry location")
	game.request_quit()
	check(paused, "Quit confirmation does not pause world")
	game.get_child(game.get_child_count() - 1).canceled.emit()
	check(not paused, "Cancel quit does not resume world")
	game.close_overlay()
	game.show_menu()
	await capture("08-pause")
	game.close_overlay()
	game.show_inventory()
	await capture("09-inventory")
	var invalid := {"version": 3, "state": finished.duplicate(true), "player_name": "鄭知遠", "position": [610, 535]}
	invalid.state.quest = 0
	check(not game.valid_save(invalid), "Unfinished journey marked complete accepted")
	invalid.state.quest = 3
	invalid.player_name = ""
	check(not game.valid_save(invalid), "Missing v3 name accepted")
	# Different local names map to different safe filenames.
	session.save_override = ""
	var first_path: String = session.active_save_path()
	session.player_name = "另一名行旅"
	check(session.active_save_path() != first_path and not session.active_save_path().contains("另一名"), "Profiles share unsafe save path")
	session.save_override = paths[1]
	session.player_name = "鄭知遠"
	# Import copies a valid v1 file; never removes its source.
	var legacy := {"version": 1, "state": finished.duplicate(true), "position": [610, 535]}
	for key in game.TEAM_LIMITS: legacy.state.erase(key)
	legacy.state.erase("completed")
	var file := FileAccess.open(paths[2], FileAccess.WRITE)
	file.store_string(JSON.stringify(legacy))
	file.close()
	DirAccess.remove_absolute(paths[1])
	title.import_legacy()
	check(FileAccess.file_exists(paths[2]) and title.read_slot().version == 1, "Legacy import did not preserve original")
	game.load_game()
	check(game.data.completed == 0 and game.data.team_quest == 0 and game.data.quest == 3, "v1 migration invalid")
	file = FileAccess.open(paths[1], FileAccess.WRITE)
	file.store_string("broken save")
	file.close()
	title.show_home()
	check(title.continue_button.disabled, "Corrupt save allows continue")
	game.queue_free()
	await process_frame
	# Exercise actual SceneTree transitions, beyond manually mounted UI scenes.
	current_scene = title
	title.navigate = true
	title.request_new_game()
	press(title.content, "確認 · 開始新旅程")
	for i in range(3): await process_frame
	game = current_scene
	check(game.scene_file_path == "res://street.tscn" and game.managed_journey and game.data.completed == 0, "Real title-to-game transition failed")
	game.return_to_title()
	for i in range(3): await process_frame
	check(current_scene.scene_file_path == "res://title.tscn" and current_scene.page == "home", "Real game-to-title transition failed")
	current_scene.queue_free()
	current_scene = null
	await process_frame
	restore()
	print("JOURNEY: login/profile isolation/settings; new/continue/overwrite cancel; full letter/duel/6v6/reward/departure/ending; free recovery/shop; auto save/resume; quit pause; v1 migration/import; corrupt/v3 validation. Failures: %d" % failures)
	quit(1 if failures else 0)
