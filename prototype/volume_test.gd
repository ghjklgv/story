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

func capture(path: String, small := false) -> void:
	if not screenshots: return
	await process_frame
	await RenderingServer.frame_post_draw
	var image := root.get_texture().get_image()
	if small: image.resize(640, 400, Image.INTERPOLATE_LANCZOS)
	image.save_png(path)

func run() -> void:
	var game = load("res://street.tscn").instantiate()
	root.add_child(game)
	await process_frame
	var progress: Dictionary = game.data.duplicate(true)
	var location: Vector2 = game.player
	game.show_volume_demo()
	var demo = game.overlay.get_child(game.overlay.get_child_count() - 1)
	check(not demo.flat.pseudo3d and demo.volume.pseudo3d, "Comparison modes not distinct")
	check(demo.volume.meshes.size() == 6, "Missing deformed mesh poses")
	for i in range(6):
		var arrays: Array = demo.volume.meshes[i].surface_get_arrays(0)
		check(arrays[Mesh.ARRAY_VERTEX].size() == 825 and arrays[Mesh.ARRAY_INDEX].size() == 4608, "Invalid mesh grid")
		var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		check(is_equal_approx(vertices[-1].y, 0.0), "Mesh feet are not anchored")
	demo.set_volume(false)
	check(not demo.volume.pseudo3d, "Cannot disable volume")
	demo.set_volume(true)
	if screenshots:
		DirAccess.make_dir_recursive_absolute("res://artifacts/volume/frames")
		await create_timer(0.2).timeout
		await capture("res://artifacts/volume/comparison.png")
		for i in range(24):
			# Deterministic preview timing, independent of disk-write frame rate.
			demo.process_mode = Node.PROCESS_MODE_DISABLED
			demo.volume.clock = i * 0.13
			demo.volume.light_sweep = sin(i * 0.13 * 1.4) * 0.8
			demo.volume.lean = sin(i * 0.13 * 1.4) * 0.5
			demo.volume.update_volume()
			await capture("res://artifacts/volume/frames/%02d.png" % i, true)
			demo.process_mode = Node.PROCESS_MODE_INHERIT
	for pose in ["attack", "defend", "damage", "cast"]:
		demo.play_pose(pose)
		check(demo.busy and demo.volume.pose == pose, "Pose preview did not start")
		demo.play_pose("dead")
		check(demo.volume.pose == pose, "Repeated pose click bypassed lock")
		await create_timer(1.1).timeout
		check(not demo.busy and demo.volume.pose == "idle", "Pose preview did not return to idle")
	game.close_overlay()
	check(game.mode == "world" and game.data == progress and game.player == location, "Preview changed game progress")
	game.start_battle()
	var battle = game.combat_view
	check(battle.pseudo3d_enabled and battle.hero.pseudo3d, "Combat volume not enabled")
	battle.toggle_volume()
	check(not battle.hero.pseudo3d and not battle.enemy.pseudo3d, "Combat comparison did not toggle both actors")
	game.finish_battle(false)
	print("VOLUME: six subdivided meshes; anchored feet; flat/volume toggle; four pose previews; input lock; exploration return; combat integration. Failures: %d" % failures)
	game.queue_free()
	await process_frame
	quit(1 if failures else 0)
