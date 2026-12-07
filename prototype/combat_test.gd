extends SceneTree

var failures := 0
var screenshots := false

func check(value: bool, text: String) -> void:
	if not value:
		failures += 1
		push_error(text)

func _initialize() -> void:
	screenshots = "--screenshots" in OS.get_cmdline_user_args()
	call_deferred("run")

func capture(name: String) -> void:
	if not screenshots: return
	await process_frame
	await RenderingServer.frame_post_draw
	DirAccess.make_dir_recursive_absolute("res://artifacts/combat")
	root.get_texture().get_image().save_png("res://artifacts/combat/" + name + ".png")

func wait_action(view: Control) -> void:
	for i in range(60):
		await create_timer(0.025).timeout
		if not is_instance_valid(view) or view.state in [view.State.IDLE, view.State.DEAD]: return
	check(false, "Combat action timed out")

func run() -> void:
	var game = load("res://street.tscn").instantiate()
	root.add_child(game)
	await process_frame
	var original: Dictionary = game.data.duplicate(true)
	var position: Vector2 = game.player
	game.start_battle()
	var view: Control = game.combat_view
	check(view.state == view.State.IDLE and game.mode == "battle", "Combat did not enter idle")
	for actor in [view.hero, view.enemy]:
		check(actor.frames.size() == 6, "Missing six combat poses")
		for texture in actor.frames:
			check(texture.get_width() > 20 and texture.get_height() > 40, "Empty combat pose")
	check(view.hero.scale.x > 0 and view.enemy.scale.x < 0, "Combatants not facing one another")
	await capture("01-ready")
	game.battle_action("guard")
	check(view.state == view.State.DEFEND, "Guard did not enter defend state")
	game.battle_action("guard")
	check(game.enemy_hp == 70 and game.momentum == 0, "Duplicate input resolved during animation")
	await create_timer(0.3).timeout
	await capture("02-parry")
	await wait_action(view)
	check(game.enemy_hp == 58 and game.opening and game.momentum == 3, "Counter resolved more than once")
	check(not view.accepts("heal") and not view.accepts("attack"), "Opening accepted invalid action")
	for i in range(20):
		if view.state == view.State.DEAD: break
		game.battle_action("follow" if game.opening else ["guard", "feint", "attack"][game.turn % 3])
		await wait_action(view)
	check(view.state == view.State.DEAD and game.enemy_hp == 0, "Victory did not wait at result")
	check(game.data.duels == original.duels, "Battle settled before result confirmation")
	await capture("03-victory")
	game.finish_battle(true)
	game.finish_battle(true)
	check(game.data.duels == original.duels + 1 and game.data.wins == original.wins + 1, "Duplicate settlement")
	check(game.player == position and game.data.quest == original.quest, "Return changed location/quest")
	game.close_overlay()
	game.data.hp = 10
	game.start_battle()
	view = game.combat_view
	game.battle_action("attack")
	await wait_action(view)
	check(view.state == view.State.DEAD and game.battle_hp == 0, "Defeat did not show result")
	game.finish_battle(false)
	game.close_overlay()
	check(game.data.hp == 15 and game.data.duels == original.duels + 2, "Defeat did not return safely")
	game.data.hp = 50
	game.start_battle()
	view = game.combat_view
	game.battle_action("heal")
	check(view.state == view.State.CAST, "Heal did not enter cast state")
	await wait_action(view)
	check(game.battle_hp == 69 and game.data.herbs == original.herbs - 1, "Animated heal resolved incorrectly")
	view.request("surrender")
	check(game.mode == "dialogue" and game.data.duels == original.duels + 3, "Surrender did not return")
	game.close_overlay()
	check(game.player == position, "Exploration location was lost")
	print("COMBAT: role identity; six poses; facing; animation FSM; input lock; counter/follow; victory/result/settlement-once; defeat; heal; surrender; shared data/return. Failures: %d" % failures)
	game.queue_free()
	await process_frame
	quit(1 if failures else 0)
