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

func capture(name: String) -> void:
	if not screenshots: return
	for i in range(5):
		await process_frame
		await RenderingServer.frame_post_draw
	DirAccess.make_dir_recursive_absolute("res://artifacts/hd2d-v3")
	root.get_texture().get_image().save_png("res://artifacts/hd2d-v3/" + name + ".png")

func frame_image(hd) -> Image:
	for i in range(3):
		await process_frame
		await RenderingServer.frame_post_draw
	return hd.viewport.get_texture().get_image()

func changed_pixels(a: Image,b: Image,rect: Rect2i) -> int:
	var count := 0
	for y in range(maxi(0,rect.position.y),mini(a.get_height(),rect.end.y)):
		for x in range(maxi(0,rect.position.x),mini(a.get_width(),rect.end.x)):
			var first := a.get_pixel(x,y)
			var second := b.get_pixel(x,y)
			if absf(first.r-second.r)+absf(first.g-second.g)+absf(first.b-second.b) > 0.08: count += 1
	return count

func run() -> void:
	var game = load("res://hd2d_demo.tscn").instantiate()
	root.add_child(game)
	await process_frame
	game.set_process(false)
	var hd = game.hd_view
	var default_yaw: float = hd.yaw
	var default_distance: float = hd.distance
	hd.set_process(false)
	hd.sync(0)
	check(game.map_id == "ferry" and hd.visible and not game.background.visible and not game.actors.visible, "HD renderer not active")
	check(hd.viewport.own_world_3d and hd.mesh_count > 100 and hd.hero is Sprite3D and hd.sun.shadow_enabled, "Missing real 3D world/geometry/sprite/shadows")
	check(hd.hero_frames.size() == 4 and hd.hero.texture.get_height() == 104, "Missing four pixel character frames")
	# Actual movement must change limb pixels, remain still when blocked, and stop for overlays.
	for direction in range(4):
		game.facing = direction
		var previous: Image = hd.hero_walk_frames[direction][3].get_image()
		var opposite: Image = hd.hero_walk_frames[direction][7].get_image()
		check(changed_pixels(previous,opposite,Rect2i(0,35,previous.get_width(),69)) > 25, "Walk cycle has no limb motion")
	if screenshots:
		var strip := Image.create(640,416,false,Image.FORMAT_RGBA8)
		for direction in range(4):
			for step in range(8):
				var pixels: Image = hd.hero_walk_frames[direction][step+1].get_image()
				strip.blit_rect(pixels,Rect2i(Vector2i.ZERO,pixels.get_size()),Vector2i(step*80,direction*104))
		strip.save_png("res://artifacts/walk-cycle.png")
	game.player += Vector2(8,0)
	hd.sync(0.05)
	check(hd.hero_frame_index > 0, "Movement did not start walk cycle")
	hd.sync(0.05)
	check(hd.hero_frame_index == 0, "Stationary character kept walking")
	# 部件骨架：四個朝向各有 idle／walk／run，側面大腿確實在關節旋轉，子視窗有畫出角色。
	if hd.rig != null:
		check(hd.rig.players.size() == 4, "Cutout rig missing facings")
		for p in hd.rig.players:
			for anim in ["idle","walk","run"]: check(p.has_animation(anim), "Cutout rig missing animation " + anim)
		var thigh: Node2D = hd.rig.rigs[1].get_node("Skeleton2D/hip/thigh1")
		hd.rig.set_pose(1, "walk", 0.25)
		var r0 := thigh.rotation
		hd.rig.set_pose(1, "walk", 0.75)
		check(absf(thigh.rotation - r0) > 0.3, "Cutout rig legs do not swing")
		await RenderingServer.frame_post_draw
		var drawn: Image = hd.rig.texture().get_image()
		check(drawn.get_used_rect().size.y > 80, "Cutout rig rendered nothing")
		hd.rig.set_pose(game.facing, "idle", 0.0)
	# 跑步：雙擊目的地，速度超過步行上限並改用跑步格（10～17）。
	check(hd.hero_walk_frames[0].size() >= 18, "Missing run frames")
	check(changed_pixels(hd.hero_walk_frames[1][3].get_image(),hd.hero_walk_frames[1][12].get_image(),Rect2i(0,0,40,104)) > 20, "Run frames identical to walk frames")
	var run_start: Vector2 = game.player
	game.set_destination(Vector2(1000,520),"",true)
	var top := 0.0
	for i in range(40):
		game._process(1.0/60.0)
		hd.sync(1.0/60.0)
		top = maxf(top, game.velocity.length())
	check(game.running and top > game.WALK_SPEED + 40.0, "Double-click destination did not run")
	if hd.rig != null: check(hd.rig.current_anim == "run", "Running character did not use run animation")
	else: check(hd.hero.texture in hd.hero_walk_frames[game.facing].slice(10,18), "Running character did not use run frames")
	for i in range(300):
		game._process(1.0/60.0)
		if game.path.is_empty() and game.velocity.length() < 0.1: break
	check(not game.running, "Running state stuck after arriving")
	game.player = run_start
	game.path.clear()
	hd.sync(0.05)
	game.show_sheet("暫停", "")
	game.player += Vector2(8,0)
	hd.sync(0.05)
	check(hd.hero_frame_index == 0, "Paused character kept walking")
	game.close_overlay(false)
	game.facing = 0
	var art = load("res://ferry_art.gd")
	for index in range(4):
		check(art.atlas_part("materials",index) != null and art.atlas_part("foliage",index) != null, "Missing generated runtime material/foliage quadrant")
	if RenderingServer.get_current_rendering_method() == "forward_plus":
		check(hd.camera.attributes != null and hd.camera.attributes.dof_blur_far_enabled and hd.camera.attributes.dof_blur_near_enabled, "Native depth-of-field not configured")
	if screenshots:
		DirAccess.make_dir_recursive_absolute("res://artifacts/hd2d")
		hd.hero.texture.get_image().save_png("res://artifacts/hd2d/hero-runtime.png")
	await capture("01-3d")
	var progress: Dictionary = game.data.duplicate(true)
	var location: Vector2 = game.player
	game.toggle_hd()
	check(not hd.visible and game.background.visible and game.actors.visible and game.data == progress and game.player == location, "Flat comparison altered progress")
	await capture("02-flat")
	game.toggle_hd()
	hd.sync(0)
	for point in [Vector2(650,550),Vector2(400,515),Vector2(1020,330)]:
		var projected: Vector2 = hd.projected(point)
		var mapped: Variant = hd.ground_at(projected)
		check(mapped is Vector2 and mapped.distance_to(point) < 10, "Projection does not map back to logical ground")
	var mouse := InputEventMouseButton.new()
	mouse.button_index = MOUSE_BUTTON_LEFT
	mouse.pressed = true
	mouse.position = hd.projected(game.points.herb) - Vector2(0,20)
	mouse.global_position = mouse.position
	root.push_input(mouse,true)
	await process_frame
	check(game.pending_person == "herb" and game.path.size() > 0, "Real mouse click did not select projected herb marker")
	for point in game.path: check(game.walkable(point), "3D click route crosses invalid floor")
	game.path.clear()
	game.pending_person = ""
	var previous_camera: Vector3 = hd.camera.position
	game.player = Vector2(980,385)
	hd.sync(1.0)
	check(hd.camera.position.distance_to(previous_camera) > 1.0 and hd.hero.position.distance_to(hd.logical_to_world(game.player)) < 0.3, "Camera/hero do not follow movement")
	var right := InputEventMouseButton.new()
	right.button_index = MOUSE_BUTTON_RIGHT
	right.pressed = true
	hd.handle_mouse(right)
	var motion := InputEventMouseMotion.new()
	motion.relative = Vector2(55,0)
	hd.handle_mouse(motion)
	hd.sync(0)
	check(hd.yaw < -0.1, "Camera orbit does not work")
	await capture("03-pier-orbit")
	var wheel := InputEventMouseButton.new()
	wheel.button_index = MOUSE_BUTTON_WHEEL_UP
	wheel.pressed = true
	hd.handle_mouse(wheel)
	check(hd.distance < default_distance, "Camera zoom does not work")
	hd.reset_camera()
	check(is_equal_approx(hd.yaw,default_yaw) and hd.distance == default_distance, "Camera reset failed")
	var before_phase: float = hd.phase
	game.show_sheet("暫停", "")
	hd.sync(1.0)
	check(is_equal_approx(hd.phase,before_phase) and not hd.dragging, "World effects/input did not pause for overlay")
	game.close_overlay(false)
	var before_boat: float = hd.boat.position.y
	hd.sync(1.0)
	check(hd.phase > before_phase and hd.boat.position.y != before_boat, "Water/boat animation not advancing")
	await physics_frame
	var at: Vector3 = hd.logical_to_world(Vector2(650,550))
	var ray := PhysicsRayQueryParameters3D.create(at+Vector3.UP*5,at-Vector3.UP*5,1)
	var hit: Dictionary = hd.world.get_world_3d().direct_space_state.intersect_ray(ray)
	check(not hit.is_empty(), "3D terrain has no ray collision surface")
	var roof: Vector3 = hd.logical_to_world(Vector2(350,305))
	ray = PhysicsRayQueryParameters3D.create(roof+Vector3.UP*8,roof-Vector3.UP,2)
	hit = hd.world.get_world_3d().direct_space_state.intersect_ray(ray)
	check(not hit.is_empty(), "House roof is not physical 3D geometry")
	if DisplayServer.get_name() != "headless":
		hd.set_process(false)
		game.player = Vector2(76,600)
		hd.focus_ready = false
		hd.sync(0)
		hd.hero.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var foot: Vector2 = hd.projected(game.player)*Vector2(float(hd.viewport.size.x)/1280,float(hd.viewport.size.y)/800)
		var rect := Rect2i(Vector2i(foot)-Vector2i(30,85),Vector2i(60,90))
		var with_tree: Image = await frame_image(hd)
		hd.hero.visible = false
		var without_hero: Image = await frame_image(hd)
		var occluded := changed_pixels(with_tree,without_hero,rect)
		hd.foreground_tree.visible = false
		hd.hero.visible = true
		var without_tree: Image = await frame_image(hd)
		hd.hero.visible = false
		var clean: Image = await frame_image(hd)
		var clear := changed_pixels(without_tree,clean,rect)
		check(clear > 20 and occluded < clear*0.9, "Foreground geometry does not actually occlude pixel character")
		hd.hero.visible = true
		hd.foreground_tree.visible = true
		hd.hero.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		await capture("04-occlusion")
	var count: int = hd.mesh_count
	game.apply_map("inn",Vector2(610,535))
	check(not hd.visible and hd.viewport.render_target_update_mode == SubViewport.UPDATE_DISABLED and game.background.visible, "Leaving ferry did not stop renderer")
	game.apply_map("ferry",Vector2(650,550))
	check(game.hd_view == hd and hd.mesh_count == count and hd.visible, "Reentering ferry duplicated/lost world")
	check(not game.save_game(), "Preview unexpectedly writes journey saves")
	game.queue_free()
	await process_frame
	root.get_node("GameSession").release_audio()
	await create_timer(0.12).timeout
	print("HD2D: real geometry/terrain collision/shadows/pixel actor; flat comparison; projection/mouse navigation; camera follow/orbit/zoom; world animation/pause; map lifecycle; preview isolation. Failures: %d" % failures)
	quit(1 if failures else 0)
