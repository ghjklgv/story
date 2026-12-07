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
	if small: image.resize(800, 500, Image.INTERPOLATE_LANCZOS)
	image.save_png(path)

func run() -> void:
	var game = load("res://street.tscn").instantiate()
	root.add_child(game)
	await process_frame
	var progress: Dictionary = game.data.duplicate(true)
	var location: Vector2 = game.player
	game.show_sword_turn()
	var demo = game.overlay.get_child(game.overlay.get_child_count() - 1)
	demo.playing = false
	check(demo.actor.frames.size() == 9, "Missing nine turn poses")
	if screenshots: DirAccess.make_dir_recursive_absolute("res://artifacts/sword-turn/frames")
	var source: Image = demo.actor.sheet.get_image()
	check(source.get_pixel(0, 0).a < 0.02, "Atlas background is opaque")
	for i in range(9):
		demo.seek_frame(i)
		var frame: AtlasTexture = demo.actor.frames[i]
		check(frame.region.size.x > 100 and frame.region.size.y > 100, "Invalid frame size")
		check(demo.actor.silhouette_bounds[i].size.y > 100, "Empty pose silhouette")
		check(demo.actor.silhouette_bounds[i].position.x > 5 and demo.actor.silhouette_bounds[i].end.x < frame.region.size.x - 5, "Sword or body touches adjacent cell")
		check(frame.region.position.x >= 0 and frame.region.end.x <= source.get_width() + 0.01, "Frame exceeds atlas")
		check(is_equal_approx(demo.actor.sprite.position.y / demo.actor.draw_scale, -demo.actor.ground_rows[i]), "Feet not aligned")
		await capture("res://artifacts/sword-turn/frames/%02d.png" % i, true)
		if i in [0, 2, 4, 6]: await capture("res://artifacts/sword-turn/pose-%02d.png" % i)
	demo.seek_frame(8)
	demo.step()
	check(not demo.playing and demo.actor.frame_index == 0, "Step did not wrap to ready")
	demo.restart()
	demo._process(0.43)
	check(demo.actor.frame_index == 1, "Playback timing did not advance")
	demo.toggle_play()
	var before: int = demo.actor.frame_index
	demo._process(0.5)
	check(demo.actor.frame_index == before, "Pause did not freeze frame")
	demo.toggle_speed()
	check(is_equal_approx(demo.speed, 0.45), "Slow motion did not engage")
	demo.restart()
	demo._process(0.43)
	check(demo.actor.frame_index == 0, "Slow motion timing incorrect")
	demo.toggle_speed()
	demo.restart()
	demo._process(3.4)
	check(demo.actor.frame_index >= 0 and demo.actor.frame_index < 9 and demo.remaining > 0, "Large frame delta broke loop")
	game.close_overlay()
	check(game.mode == "world" and game.data == progress and game.player == location, "Demo changed progress")
	print("SWORD TURN: nine poses; transparent atlas; stable ground; timed playback; pause/step/wrap; slow motion; large delta; return without changing progress. Failures: %d" % failures)
	game.queue_free()
	await process_frame
	quit(1 if failures else 0)
