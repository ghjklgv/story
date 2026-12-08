extends SceneTree

var failures := 0
var screenshots := false

func _initialize() -> void:
	screenshots = "--screenshots" in OS.get_cmdline_user_args()
	call_deferred("run")

func check(value: bool, message: String) -> void:
	if not value:
		failures += 1
		push_error(message)

func press(parent: Node, text: String) -> void:
	for child in parent.get_children():
		if child is Button and child.text == text:
			child.pressed.emit()
			return
	check(false, "Missing UI button: " + text)

func capture(name: String) -> void:
	if not screenshots: return
	for i in range(4):
		await process_frame
		await RenderingServer.frame_post_draw
	DirAccess.make_dir_recursive_absolute("res://artifacts/team-quest")
	root.get_texture().get_image().save_png("res://artifacts/team-quest/" + name + ".png")

func run() -> void:
	var game = load("res://street.tscn").instantiate()
	root.add_child(game)
	await process_frame
	game.process_mode = Node.PROCESS_MODE_DISABLED
	game.battle_animations = false
	var save_path: String = game.SAVE_PATH
	var existed := FileAccess.file_exists(save_path)
	var original := FileAccess.get_file_as_bytes(save_path) if existed else PackedByteArray()
	var position: Vector2 = game.player
	game.start_team_battle()
	check(game.mode == "world", "Unaccepted mission can enter combat")
	game.interact("board")
	await capture("01-notice")
	press(game.content, "接下林前合練")
	check(game.data.team_quest == 1 and game.quest_target() == "exit", "Notice did not accept/mark mission")
	var accepted: Dictionary = game.data.duplicate(true)
	game.accept_team_quest()
	check(game.data == accepted, "Duplicate acceptance changed progress")
	game.interact("exit")
	press(game.content, "與同伴前往合練")
	var field = game.field_view
	field.auto_enemies = false
	check(game.mode == "team_battle" and field.mission and field.model.units.size() == 12, "Exit did not enter 6v6 mission")
	field.model.units[0].hp = 50
	field.command("heal", 0)
	check(field.model.herbs == game.data.herbs - 1 and field.model.hero_state().hp == 75, "Mission medicine not consumed")
	var saved := FileAccess.get_file_as_bytes(save_path)
	check(not game.save_game(), "Battle permits saving incomplete state")
	game.load_game()
	check(game.mode == "team_battle" and FileAccess.get_file_as_bytes(save_path) == saved, "Battle load/save changed state")
	field.command("attack", 6)
	var actions: int = field.model.actions
	field.reset_battle()
	check(field.model.actions == actions, "Mission allows resetting losses")
	field.busy = true
	field.leave()
	check(game.mode == "team_battle", "Can leave mid animation")
	field.busy = false
	field.leave()
	check(game.mode == "world" and game.data.team_battles == 1 and game.data.team_quest == 1 and game.player == position, "Retreat did not settle once/retain position")
	check(game.data.herbs == accepted.herbs - 1 and game.data.hp == 75, "Retreat did not preserve medicine use")
	check(game.data.minutes == accepted.minutes + 30 and game.field_view == null and field.get_parent() == null, "Return did not spend time/release battle scene")
	var retreated: Dictionary = game.data.duplicate(true)
	field.leave()
	check(game.data == retreated, "Repeated return settled twice")
	game.start_team_battle()
	field = game.field_view
	field.auto_enemies = false
	for unit in field.model.units:
		if unit.side == 0: unit.hp = 0
	check(field.model.finished(), "Full wipe with unused reserves did not conclude")
	field.refresh()
	field.leave()
	check(game.data.hp == 15 and game.data.team_battles == 2 and game.data.team_quest == 1, "Defeat cannot safely return/retry")
	# Restore through existing inn rest, then play the full battle using real commands.
	game.choose_dialogue("rest")
	game.close_overlay()
	game.data.inner = 36
	game.interact("exit")
	press(game.content, "與同伴前往合練")
	field = game.field_view
	field.auto_enemies = false
	check(field.model.units[0].hp == game.data.hp and field.model.units[0].inner == 36, "Exploration resources not shared")
	# Defeated hero is replaced by an acting ally; keep the hero's own result.
	field.model.units[0].hp = 0
	for unit in field.model.units: unit.at = field.model.tick + 0.08 + unit.id * 0.08
	field.model.units[1].at = field.model.tick
	field.command("replace", 0, 0)
	check(field.model.hero_state().id == -1 and field.model.hero_state().hp == 0, "Mission fallen hero did not enter reserves")
	await capture("02-mission")
	for i in range(800):
		if field.model.finished(): break
		var actor: int = field.model.current()
		if field.model.units[actor].side == 1:
			field.enemy_turn()
		else:
			var targets: Array[int] = field.model.legal_targets(actor)
			var target: int = targets[0]
			for id in targets:
				if field.model.units[id].hp < field.model.units[target].hp: target = id
			field.command("pierce" if field.model.units[target].intent == "架招" and field.model.units[actor].inner >= 12 else "attack", target)
	check(field.model.finished() and field.model.living(1).is_empty(), "Full battle cannot reach victory")
	await capture("03-victory")
	var hero_hp: int = maxi(15, field.model.hero_state().hp)
	var hero_inner: int = field.model.hero_state().inner
	var before_money: int = game.data.money
	field.leave()
	check(game.data.team_quest == 2 and game.data.team_wins == 1 and game.data.team_battles == 3, "Victory did not unlock reward")
	check(game.data.hp == hero_hp and game.data.inner == hero_inner and game.player == position, "Resources/position not returned")
	check(game.data.money == before_money and game.quest_target() == "board", "Reward paid before reporting")
	var victory: Dictionary = game.data.duplicate(true)
	game.data.hp = 100
	game.load_game()
	check(game.data == victory, "Victory auto save did not restore")
	game.start_team_battle()
	check(game.mode == "world", "Completed battle can be farmed")
	game.interact("board")
	await capture("04-reward")
	press(game.content, "領取謝禮 · 120 文")
	game.show_team_notice()
	game.claim_team_reward()
	check(game.data.money == before_money + 120 and game.data.team_quest == 3, "Reward missing or paid twice")
	game.close_overlay()
	check(game.quest_target() == "hostess" and game.quest_text.text.contains("掌櫃"), "Completed mission hid unfinished letter quest")
	var completed: Dictionary = game.data.duplicate(true)
	game.data.money = 0
	game.load_game()
	check(game.data == completed, "Reward auto save did not restore")
	await capture("05-return")
	# v1 saves receive defaults; v2 requires valid new fields and consistent results.
	var legacy := {"version": 1, "state": completed.duplicate(true), "position": [position.x, position.y]}
	for key in game.TEAM_LIMITS: legacy.state.erase(key)
	check(game.valid_save(legacy), "Legacy save rejected")
	var file := FileAccess.open(save_path, FileAccess.WRITE)
	file.store_string(JSON.stringify(legacy))
	file.close()
	game.load_game()
	check(game.data.team_quest == 0 and game.data.team_battles == 0 and game.data.money == completed.money, "Legacy migration lost progress")
	var invalid := {"version": 2, "state": completed.duplicate(true), "position": [position.x, position.y]}
	invalid.state.team_quest = 4
	check(not game.valid_save(invalid), "Invalid quest accepted")
	invalid.state.team_quest = 3
	invalid.state.team_wins = 0
	check(not game.valid_save(invalid), "Unwon reward state accepted")
	invalid.state.team_wins = 5
	check(not game.valid_save(invalid), "Impossible wins accepted")
	invalid.state.erase("team_quest")
	check(not game.valid_save(invalid), "Incomplete v2 save accepted")
	if existed:
		file = FileAccess.open(save_path, FileAccess.WRITE)
		file.store_buffer(original)
		file.close()
	else:
		DirAccess.remove_absolute(save_path)
	print("TEAM QUEST: notice/exit; full 6v6 victory; defeat/retry/retreat; animation lock; resources/position; reward once; auto save/load; v1 migration; invalid saves. Failures: %d" % failures)
	game.queue_free()
	await process_frame
	quit(1 if failures else 0)
