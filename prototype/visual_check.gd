extends SceneTree
## 渲染檢查與可留存的 UI 預覽；需圖形模式。

func _initialize() -> void:
	call_deferred("run")

func rendered_frames() -> void:
	for i in range(8):
		await process_frame
		await RenderingServer.frame_post_draw

func run() -> void:
	DisplayServer.window_set_title("槐里初探 · 外觀渲染檢查")
	root.size = Vector2i(1280, 800)
	var game = load("res://main.tscn").instantiate()
	root.add_child(game)
	game.show_creator(true)
	game.gender_input.selected = 1
	var look: Dictionary = load("res://appearance.gd").defaults()
	look.body = 0
	look.bust = 3
	look.outfit = 1
	look.hair = 4
	look.cloth_color = 1
	game.set_draft(look)
	await rendered_frames()
	DirAccess.make_dir_recursive_absolute("res://artifacts")
	root.get_texture().get_image().save_png("res://artifacts/appearance-editor.png")
	var portrait_before: Image = root.get_texture().get_image()
	var pixel_before: Image = game.preview.pixel.viewport.get_texture().get_image()
	look.armor = 2
	look.cloak = 2
	look.weapon = 1
	look.gloves = 2
	look.boots = 2
	game.set_draft(look)
	game.editor.profile.selected = 5
	game.editor.update_preview()
	await rendered_frames()
	root.get_texture().get_image().save_png("res://artifacts/appearance-equipped.png")
	var pixel_after: Image = game.preview.pixel.viewport.get_texture().get_image()
	if pixel_before.get_data() == pixel_after.get_data() or portrait_before.get_data() == root.get_texture().get_image().get_data():
		push_error("Equipment did not change both portrait and pixel renders")
		quit(1)
		return
	# Each visible equipment slot and each adult body/bust size must change the actual pixel image.
	var appearance = load("res://appearance.gd")
	for key in ["body", "bust", "armor", "cloak", "weapon", "gloves", "boots"]:
		var previous := PackedByteArray()
		var variants: int = appearance.LIMITS[appearance.KEYS.find(key)]
		for value in (appearance.GENERAL_BUST_IDS if key == "bust" else range(variants)):
			var sample: Dictionary = appearance.defaults()
			sample[key] = value
			game.set_draft(sample)
			await rendered_frames()
			var pixels: PackedByteArray = game.preview.pixel.viewport.get_texture().get_image().get_data()
			if pixels == previous:
				push_error("Pixel variants identical: " + key + " " + str(value))
				quit(1)
				return
			previous = pixels
	game.set_draft(look)
	var profile_pixels: Array[PackedByteArray] = []
	for i in range(game.editor.PROFILES.size()):
		game.editor.profile.selected = i
		game.editor.update_preview()
		await rendered_frames()
		var pixels: PackedByteArray = game.preview.pixel.viewport.get_texture().get_image().get_data()
		if pixels in profile_pixels:
			push_error("Personality styles render identically: " + str(i))
			quit(1)
			return
		profile_pixels.append(pixels)
	game.confirm_appearance()
	await rendered_frames()
	root.get_texture().get_image().save_png("res://artifacts/appearance-world.png")
	game.interact("father")
	await rendered_frames()
	root.get_texture().get_image().save_png("res://artifacts/appearance-dialogue.png")
	game.queue_free()
	await process_frame
	var board := Control.new()
	root.add_child(board)
	var font := SystemFont.new()
	font.font_names = PackedStringArray(["Microsoft JhengHei", "Noto Sans CJK TC"])
	var theme := Theme.new()
	theme.default_font = font
	theme.default_font_size = 18
	board.theme = theme
	var samples := [
		[0, 0, 0, 0, {}, "纖瘦 × 平 × 常服"],
		[0, 4, 0, 0, {}, "纖瘦 × 超大 × 常服"],
		[3, 4, 0, 0, {}, "肥胖 × 超大 × 常服"],
		[4, 2, 1, 0, {"trait_order": -70, "trait_temper": -60}, "壯碩 × 適中 × 皮甲 × 守禮沉靜"],
		[0, 4, 0, 1, {"trait_order": 70, "trait_temper": 70}, "纖瘦 × 超大 × 披肩 × 灑脫剛烈"],
		[1, 2, 2, 2, {"trait_order": -60, "trait_heart": -70}, "勻稱 × 適中 × 札甲披風 × 重情"]]
	for i in range(samples.size()):
		var sample: Array = samples[i]
		var tile := VBoxContainer.new()
		tile.position = Vector2(16 + (i % 3) * 420, 15 + int(i / 3) * 390)
		board.add_child(tile)
		var title := Label.new()
		title.text = sample[5]
		title.modulate = Color("e9dfc7")
		tile.add_child(title)
		var view = load("res://character_preview.gd").new()
		view.custom_minimum_size = Vector2(405, 340)
		view.age = 18
		view.gender = "female"
		view.look.body = sample[0]
		view.look.bust = sample[1]
		view.look.armor = sample[2]
		view.look.cloak = sample[3]
		view.look.hair = 1
		view.look.outfit = 1
		view.traits = sample[4]
		tile.add_child(view)
	await rendered_frames()
	root.get_texture().get_image().save_png("res://artifacts/appearance-combinations.png")
	print("VISUAL: editor, equipment/personality and world rendered; equipment changes both portrait and pixel texture.")
	board.queue_free()
	await process_frame
	quit()
