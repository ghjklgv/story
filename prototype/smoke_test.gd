extends SceneTree

var failures := 0

func check(condition: bool, detail: String) -> void:
	if not condition:
		failures += 1
		push_error(detail)

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	var game = load("res://main.tscn").instantiate()
	root.add_child(game)
	await process_frame
	# Walk every combination of all three opening choices, for both genders.
	var source := FileAccess.get_file_as_string("res://opening.txt")
	var routes := 0
	for gender in ["male", "female"]:
		for first in range(4):
			for second in range(4):
				for third in range(4):
					var values: Dictionary = game.defaults()
					values.player_gender = gender
					var dialogue = load("res://dialogue_runner.gd").new()
					dialogue.load_text(source, values)
					var choices := [first, second, third]
					var index := 0
					var completed := false
					var gender_line := false
					for step in range(100):
						var beat: Dictionary = dialogue.next()
						if beat.has("end"):
							completed = true
							break
						if beat.has("choices"):
							dialogue.choose(beat.choices[choices[index]])
							index += 1
						elif beat.has("text"):
							check(not "{{" in beat.text and not "[expr" in beat.text, "Unresolved dialogue markup")
							if "姊妹倆" in beat.text or "兄妹倆" in beat.text:
								gender_line = true
								check(("姊妹倆" in beat.text) == (gender == "female"), "Wrong gender branch")
					check(completed and dialogue.error.is_empty(), "Opening did not complete: " + dialogue.error)
					check(index == 3 and values.flag_ev_home_001_done and values.ma_sang_zi_quan_layer == 1, "Opening progression missing")
					check(gender_line == (third == 3), "Conditional choice did not run")
					routes += 1
	game.state = game.defaults()
	game.state.flag_ev_home_001_done = true
	game.train()
	check(game.state.day == 4 and game.state.stat_liliang == 22, "Training did not resolve")
	game.train()
	check(game.state.day == 4, "Training reward duplicated")
	game.start_battle()
	for step in range(20):
		if game.mode != "battle":
			break
		game.battle_action("follow" if game.opening else ["guard", "feint", "attack"][game.turn % 3])
	check(game.state.last_result == "勝" and game.state.duels == 1 and game.state.day == 5, "Counter strategy did not win or settle")
	game.start_battle()
	for step in range(20):
		if game.mode != "battle":
			break
		game.battle_action(["feint", "attack", "feint"][game.turn % 3])
	check(game.state.last_result == "負" and game.state.duels == 2, "Defeat did not settle")
	game.start_battle()
	game.finish_battle(false)
	check(game.state.duels == 3, "Surrender did not settle")
	var appearance = load("res://appearance.gd")
	var before: Dictionary = game.state.duplicate(true)
	game.show_creator(false)
	game.set_draft({"hair": 4, "body": 2, "outfit": 2, "skin": 4, "hair_color": 3, "cloth_color": 1, "accent_color": 2})
	check(game.preview.look.hair == 4 and game.preview.look.outfit == 2, "Preview did not update")
	check(game.state.appearance == before.appearance, "Preview mutated live state")
	game.cancel_appearance()
	check(game.state == before, "Cancel changed progression or appearance")
	game.show_creator(false)
	game.appearance_selectors.hair.select(2)
	game.appearance_selectors.hair.item_selected.emit(2)
	game.palette_buttons.cloth_color[4].pressed.emit()
	game.confirm_appearance()
	check(game.state.appearance.hair == 2 and game.state.appearance.cloth_color == 4, "Appearance selection not applied")
	check(game.state.day == before.day and game.state.duels == 3, "Appearance edit changed gameplay")
	game.show_creator(true)
	game.cancel_appearance()
	check(game.state.duels == 3, "Cancelled new character erased current progress")
	for i in range(100):
		var sample: Dictionary = appearance.random_look()
		check(appearance.valid(sample) and sample.bust in appearance.GENERAL_BUST_IDS, "Invalid randomized appearance")
	var invalid_look: Dictionary = appearance.defaults()
	invalid_look.hair = -1
	check(not appearance.valid(invalid_look), "Invalid style accepted")
	invalid_look.hair = 0.5
	check(not appearance.valid(invalid_look), "Fractional style accepted")
	var legacy := {"version": 1, "state": game.state.duplicate(true), "position": [430, 440]}
	legacy.state.erase("appearance")
	var migrated: Dictionary = game.migrate_save(legacy)
	check(game.valid_save(migrated) and migrated.state.duels == 3, "Legacy migration failed")
	check(not legacy.state.has("appearance") and legacy.version == 1, "Migration modified original")
	var v2 := {"version": 2, "state": game.state.duplicate(true), "position": [430, 440]}
	v2.state.appearance = {"hair": 2, "body": 2, "outfit": 1, "skin": 3, "hair_color": 4, "cloth_color": 2, "accent_color": 5}
	var v3: Dictionary = game.migrate_save(v2)
	check(game.valid_save(v3) and v3.state.appearance.body == 4 and v3.state.appearance.hair == 2, "v2 migration lost body or palette")
	var combinations := 0
	for body in range(5):
		for bust in range(appearance.BUST.size()):
			for armor in range(3):
				var look: Dictionary = appearance.defaults()
				look.body = body
				look.bust = bust
				look.armor = armor
				for traits in [{}, {"trait_order": -60, "trait_temper": -60}, {"trait_order": 60, "trait_temper": 60}, {"trait_guile": 60, "trait_heart": -60, "trait_mercy": -60}]:
					var adult: Dictionary = appearance.resolve(look, traits, "female", 18)
					check(adult.body == body and adult.bust == bust, "Body/bust axes not independent")
					var child: Dictionary = appearance.resolve(look, traits, "female", 8)
					check(child.body == 1 and child.bust == 0, "Adult profile leaked into child render")
					var male: Dictionary = appearance.resolve(look, traits, "male", 18)
					check(male.bust == 0, "Female bust profile leaked into male render")
					combinations += 1
	game.show_creator(false)
	var bust_menu: OptionButton = game.editor.selectors.bust
	check(bust_menu.item_count == 5, "Expected five ordinary bust tiers")
	bust_menu.item_selected.emit(3)
	check(game.editor.look.bust == 5, "L must use its own save ID")
	var fixed_look: Dictionary = game.editor.look.duplicate(true)
	game.editor.profile.selected = 5
	game.editor.update_preview()
	check(game.editor.look == fixed_look, "Personality changed the selected physique")
	check(game.preview.traits.trait_order == -65 and game.preview.traits.trait_temper == 65 and game.preview.traits.trait_heart == -70, "Multiple personality axes not combined")
	game.cancel_appearance()
	# Preserve the player's save while checking write, reload and malformed data.
	var path: String = game.SAVE_PATH
	var existed := FileAccess.file_exists(path)
	var original := FileAccess.get_file_as_bytes(path) if existed else PackedByteArray()
	game.close_modal()
	game.save_game()
	# A second save must replace an existing file successfully on Windows.
	game.state.day += 1
	game.save_game()
	var expected: Dictionary = game.state.duplicate(true)
	game.state.day = 999
	game.player = Vector2(800, 400)
	game.load_game()
	check(game.state.day == expected.day and game.state.duels == 3 and game.player == Vector2(430, 440), "Save round trip failed")
	check(game.state.appearance == expected.appearance, "Appearance save round trip failed")
	check(not game.valid_save({"version": 1, "state": {}}), "Malformed save accepted")
	var bad := {"version": 3, "state": expected.duplicate(true), "position": ["bad", 30]}
	check(not game.valid_save(bad), "Invalid coordinates accepted")
	bad.position = [100, 200]
	check(not game.valid_save(bad), "Save inside building accepted")
	bad.position = [430, 440]
	bad.state.day = -1
	check(not game.valid_save(bad), "Negative day accepted")
	bad.state.day = 1
	bad.state.appearance.hair_color = 999
	check(not game.valid_save(bad), "Invalid saved appearance accepted")
	if existed:
		var file := FileAccess.open(path, FileAccess.WRITE)
		file.store_buffer(original)
		file.close()
	else:
		DirAccess.remove_absolute(path)
	game.show_creator(true)
	game.name_input.text = "小雨"
	game.gender_input.selected = 1
	game.set_draft({"hair": 2, "body": 0, "outfit": 1, "skin": 0, "hair_color": 1, "cloth_color": 2, "accent_color": 1})
	game.confirm_appearance()
	check(game.state.player_given == "小雨" and game.state.player_gender == "female" and game.state.appearance.hair == 2 and game.state.day == 1, "New character confirmation failed")
	print("SMOKE: %d opening routes; %d body/bust/armor/personality combinations; training; battles; appearance preview/apply/cancel; v1/v2 migration; save/load. Failures: %d" % [routes, combinations, failures])
	game.queue_free()
	await process_frame
	quit(1 if failures else 0)
