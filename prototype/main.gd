extends Node2D

const Dialogue = preload("res://dialogue_runner.gd")
const Appearance = preload("res://appearance.gd")
const CharacterPreview = preload("res://character_preview.gd")
const AppearanceEditor = preload("res://appearance_editor.gd")
const PixelActor = preload("res://pixel_actor.gd")
const SAVE_PATH := "user://huaili_save.json"
const CREAM := Color("e9dfc7")
const GOLD := Color("cfaa70")
const TEAL := Color("88b9a5")
const NAMES := {"narrator": "槐里 · 元年", "player": "你", "zheng-shouzhuo": "鄭守拙 · 父親", "zhou-shi": "周氏 · 母親", "zheng-he": "小妹", "shi-tou": "石頭"}
var state: Dictionary
var player := Vector2(430, 440)
var target := Vector2(430, 440)
var mode := "world"
var runner = Dialogue.new()
var font: SystemFont
var hud: Label
var hint: Label
var side: VBoxContainer
var modal: PanelContainer
var content: VBoxContainer
var toast: Label
var name_input: LineEdit
var gender_input: OptionButton
var appearance_draft: Dictionary
var creation_new := false
var preview: Control
var appearance_selectors: Dictionary = {}
var palette_buttons: Dictionary = {}
var facing := 0
var walk_phase := 0.0
var editor: Control
var world_pixel: Node2D
var hp := 40
var enemy_hp := 48
var momentum := 0
var opening := false
var turn := 0
var battle_log := ""
var last_result := ""
var obstacles := [Rect2(92, 180, 350, 116), Rect2(704, 190, 142, 96), Rect2(110, 486, 140, 48), Rect2(710, 485, 120, 45)]
var npcs := {"father": Vector2(365, 330), "stone": Vector2(675, 410), "well": Vector2(175, 410), "gate": Vector2(472, 567)}

func defaults() -> Dictionary:
	return {"player_given": "知遠", "player_gender": "male", "day": 1, "stat_liliang": 20, "stat_minjie": 20, "stat_yizhi": 20, "skill_wenmo": 1, "trait_mercy": 0, "trait_guile": 0, "trait_temper": 0, "trait_order": 0, "trait_heart": 0, "aff_zheng_shouzhuo": 0, "aff_shi_tou": 0, "res_shi_tou": 0, "ma_sang_zi_quan_layer": 0, "flag_ev_home_001_done": false, "trained": false, "duels": 0, "last_result": "", "appearance": Appearance.defaults()}

func _ready() -> void:
	state = defaults()
	font = SystemFont.new()
	font.font_names = PackedStringArray(["Microsoft JhengHei", "Noto Sans CJK TC", "Microsoft YaHei"])
	var theme := Theme.new()
	theme.default_font = font
	theme.default_font_size = 18
	for type in ["Button", "PanelContainer", "LineEdit", "OptionButton"]:
		var normal := StyleBoxFlat.new()
		normal.bg_color = Color("1b302f")
		normal.border_color = Color("597167")
		normal.set_border_width_all(1)
		normal.set_corner_radius_all(5)
		normal.content_margin_left = 16
		normal.content_margin_right = 16
		normal.content_margin_top = 10
		normal.content_margin_bottom = 10
		theme.set_stylebox("panel" if type == "PanelContainer" else "normal", type, normal)
		var hover := normal.duplicate()
		hover.bg_color = Color("34534a")
		hover.border_color = GOLD
		theme.set_stylebox("hover", type, hover)
		theme.set_stylebox("focus", type, hover)
		theme.set_color("font_color", type, CREAM)
	var ui := CanvasLayer.new()
	add_child(ui)
	var root := Control.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.theme = theme
	ui.add_child(root)
	get_tree().auto_accept_quit = true
	var return_button := button("返回初探篇", return_to_journey, root)
	return_button.position = Vector2(1030, 30)
	return_button.size = Vector2(210, 42)
	world_pixel = PixelActor.new()
	add_child(world_pixel)
	hud = label_at(root, Vector2(38, 25), Vector2(1200, 90), "", 22)
	hint = label_at(root, Vector2(45, 625), Vector2(835, 70), "", 18)
	var sidebar := PanelContainer.new()
	sidebar.position = Vector2(925, 145)
	sidebar.size = Vector2(315, 555)
	root.add_child(sidebar)
	side = VBoxContainer.new()
	side.add_theme_constant_override("separation", 10)
	sidebar.add_child(side)
	toast = label_at(root, Vector2(45, 725), Vector2(1190, 45), "WASD／方向鍵移動 · 點地面前往 · E 互動 · F5 存檔 · F9 讀檔", 17)
	modal = PanelContainer.new()
	modal.position = Vector2(170, 160)
	modal.size = Vector2(940, 530)
	root.add_child(modal)
	content = VBoxContainer.new()
	content.add_theme_constant_override("separation", 12)
	modal.add_child(content)
	refresh()
	show_title()

func label_at(parent: Node, pos: Vector2, dimensions: Vector2, text_value: String, font_size: int) -> Label:
	var item := Label.new()
	item.position = pos
	item.size = dimensions
	item.text = text_value
	item.add_theme_color_override("font_color", CREAM)
	item.add_theme_font_size_override("font_size", font_size)
	parent.add_child(item)
	return item

func clear_content() -> void:
	for child in content.get_children():
		content.remove_child(child)
		child.queue_free()
	modal.position = Vector2(170, 160)
	modal.size = Vector2(940, 530)
	modal.show()

func heading(text_value: String, small := false) -> void:
	var item := Label.new()
	item.text = text_value
	item.add_theme_font_size_override("font_size", 18 if small else 30)
	item.add_theme_color_override("font_color", TEAL if small else GOLD)
	content.add_child(item)

func paragraph(text_value: String) -> void:
	var item := Label.new()
	item.text = text_value
	item.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	item.custom_minimum_size = Vector2(850, 64)
	item.add_theme_color_override("font_color", CREAM)
	content.add_child(item)

func button(text_value: String, callback: Callable, parent: Node = content) -> Button:
	var item := Button.new()
	item.text = text_value
	item.custom_minimum_size.y = 42
	item.pressed.connect(callback)
	parent.add_child(item)
	return item

func show_title() -> void:
	mode = "title"
	clear_content()
	heading("槐里初探")
	heading("元年春 · 八歲 · 鄭家院子", true)
	paragraph("院裡的拳，牆外的江湖。\n先去找父親，學會站穩，再試試石頭的拳頭。")
	button("建立角色 · 外觀捏人", func(): show_creator(true))
	button("槐下驛 · 初探篇", return_to_journey)
	var load_button := button("繼續上次的故事", load_game)
	load_button.disabled = not FileAccess.file_exists(SAVE_PATH)

func return_to_journey() -> void:
	GameSession.launch_request = "continue" if FileAccess.file_exists(GameSession.active_save_path()) else "new"
	get_tree().change_scene_to_file("res://street.tscn")

func start_new() -> void:
	var given := name_input.text.strip_edges()
	var gender := "male" if gender_input.selected == 0 else "female"
	state = defaults()
	state.player_given = given if not given.is_empty() else "知遠"
	state.player_gender = gender
	state.appearance = appearance_draft.duplicate(true)
	player = Vector2(430, 440)
	facing = 0
	close_modal()

func show_creator(is_new := false) -> void:
	creation_new = is_new
	appearance_draft = Appearance.defaults() if is_new else state.appearance.duplicate(true)
	mode = "creator"
	clear_content()
	modal.position = Vector2(65, 40)
	modal.size = Vector2(1150, 720)
	heading("衣形 · 身材 × 裝備 × 性格")
	heading("同一套外觀，同步生成全身立繪與像素小人", true)
	editor = AppearanceEditor.new()
	editor.look = appearance_draft.duplicate(true)
	editor.source_traits = state.duplicate(true)
	editor.is_new = is_new
	editor.given = "知遠" if is_new else state.player_given
	editor.gender = "male" if is_new else state.player_gender
	content.add_child(editor)
	editor.changed.connect(func(): appearance_draft = editor.look.duplicate(true))
	preview = editor.preview
	name_input = editor.name_input
	gender_input = editor.gender_input
	appearance_selectors = editor.selectors
	palette_buttons = editor.palettes
	var footer := HBoxContainer.new()
	footer.add_theme_constant_override("separation", 12)
	content.add_child(footer)
	var confirm := button("確認外觀 · 走進槐里" if is_new else "確認外觀 · 回院子", confirm_appearance, footer)
	confirm.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	button("取消", cancel_appearance, footer)

func set_draft(look: Dictionary) -> void:
	editor.set_look(look)
	appearance_draft = editor.look.duplicate(true)

func confirm_appearance() -> void:
	if not Appearance.valid(appearance_draft):
		return
	if creation_new:
		start_new()
	else:
		state.appearance = appearance_draft.duplicate(true)
		close_modal()
		toast.text = "外觀已套用。按 F5 可保存到存檔。"

func cancel_appearance() -> void:
	if creation_new:
		show_title()
	else:
		close_modal()

func close_modal() -> void:
	mode = "world"
	target = player
	modal.hide()
	refresh()

func refresh() -> void:
	hud.text = "槐里初探  /  鄭家院子\n元年 · 春 · 第 %d 天    鄭%s · %d 歲" % [state.day, state.player_given, game_age()]
	world_pixel.position = player
	world_pixel.configure(state.appearance, state, state.player_gender, game_age(), facing, walk_phase)
	for child in side.get_children():
		side.remove_child(child)
		child.queue_free()
	var title := Label.new()
	title.text = "此刻的你"
	title.add_theme_font_size_override("font_size", 24)
	title.add_theme_color_override("font_color", GOLD)
	side.add_child(title)
	var stats := Label.new()
	stats.text = "力量  %d     敏捷  %d\n意志  %d     文墨  %d\n\n桑梓拳  %s\n石頭敬重  %d\n切磋  %d 場" % [state.stat_liliang, state.stat_minjie, state.stat_yizhi, state.skill_wenmo, "未學" if state.ma_sang_zi_quan_layer == 0 else "入門 · 一層", state.res_shi_tou, state.duels]
	stats.add_theme_color_override("font_color", CREAM)
	side.add_child(stats)
	var quest := Label.new()
	quest.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	quest.custom_minimum_size = Vector2(270, 100)
	quest.text = "接下來\n" + ("找父親，開始開蒙。" if not state.flag_ev_home_001_done else "到井邊練功，或找石頭切磋。打完一場後，到院門回顧。")
	quest.add_theme_color_override("font_color", TEAL)
	side.add_child(quest)
	button("外觀捏人  C", func():
		if mode == "world":
			show_creator(), side)
	button("存下此刻  F5", save_game, side)
	button("讀取存檔  F9", load_game, side)
	queue_redraw()

func nearest() -> String:
	var found := ""
	var best := 83.0
	for key in npcs:
		var distance := player.distance_to(npcs[key])
		if distance < best:
			best = distance
			found = key
	return found

func _process(delta: float) -> void:
	if mode != "world":
		return
	var axis := Vector2(float(Input.is_physical_key_pressed(KEY_D) or Input.is_physical_key_pressed(KEY_RIGHT)) - float(Input.is_physical_key_pressed(KEY_A) or Input.is_physical_key_pressed(KEY_LEFT)), float(Input.is_physical_key_pressed(KEY_S) or Input.is_physical_key_pressed(KEY_DOWN)) - float(Input.is_physical_key_pressed(KEY_W) or Input.is_physical_key_pressed(KEY_UP)))
	var movement := axis.normalized() * 210 * delta
	if axis != Vector2.ZERO:
		target = player
	elif player.distance_to(target) > 3:
		movement = (target - player).limit_length(210 * delta)
	var next_pos := player + movement
	next_pos.x = clampf(next_pos.x, 65, 865)
	next_pos.y = clampf(next_pos.y, 170, 575)
	var blocked := false
	for obstacle in obstacles:
		if obstacle.grow(12).has_point(next_pos):
			blocked = true
	if not blocked:
		if player.distance_to(next_pos) > 0.1:
			walk_phase += delta * 12
			if absf(movement.x) > absf(movement.y):
				facing = 1 if movement.x > 0 else 3
			else:
				facing = 0 if movement.y > 0 else 2
		else:
			walk_phase = 0.0
		player = next_pos
	elif axis == Vector2.ZERO:
		target = player
	world_pixel.position = player
	world_pixel.configure(state.appearance, state, state.player_gender, game_age(), facing, walk_phase)
	var names := {"father": "父親", "stone": "石頭", "well": "井邊練功", "gate": "院門 · 回顧"}
	var near := nearest()
	var objective := "到井邊練功，或找石頭切磋。" if state.flag_ev_home_001_done else "走近父親開始開蒙。"
	hint.text = "[ E ]  " + names[near] if near != "" else objective + "\n點擊空地移動；走近人物或地點後按 E。"
	queue_redraw()

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		if mode == "world":
			match event.keycode:
				KEY_C: show_creator()
				KEY_E: interact(nearest())
				KEY_F5: save_game()
				KEY_F9: load_game()
		elif mode == "creator" and event.keycode == KEY_ESCAPE:
			cancel_appearance()
		elif mode == "dialogue" and event.keycode in [KEY_SPACE, KEY_ENTER]:
			if not content.has_meta("choices") or not content.get_meta("choices"):
				advance_dialogue()
	if mode == "world" and event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		var pos := get_global_mouse_position()
		if Rect2(50, 160, 830, 430).has_point(pos):
			target = pos

func interact(who: String) -> void:
	match who:
		"father":
			if not state.flag_ev_home_001_done:
				mode = "dialogue"
				runner.load_text(FileAccess.get_file_as_string("res://opening.txt"), state)
				advance_dialogue()
			else:
				message("父親", "下盤不穩，拳就是空的。到井邊練一練，也別只顧著跟石頭打架。")
		"stone":
			if not state.flag_ev_home_001_done:
				message("石頭", "拳都沒學會，先去找你爹吧。")
			else:
				clear_content()
				mode = "message"
				heading("石頭 · 切磋")
				paragraph("「鄭家的，再比一場？」\n這是點到為止的切磋。留意石頭的意圖，選對應對，再乘勢追擊。切磋消耗一天。")
				button("放馬過來", start_battle)
				button("改天再說", close_modal)
		"well":
			if not state.flag_ev_home_001_done:
				message("井邊", "先去找父親學拳，再來練功。")
			else:
				clear_content()
				mode = "message"
				heading("井邊 · 扎馬步")
				paragraph("花三天練穩下盤。力量 +2、意志 +1。\n此原型只結算第一次練功的收益。")
				var practice := button("靜下心來練三天", train)
				practice.disabled = state.trained
				button("回院子", close_modal)
		"gate": show_summary()

func message(title: String, body: String) -> void:
	mode = "message"
	clear_content()
	heading(title)
	paragraph(body)
	button("回院子", close_modal)

func advance_dialogue() -> void:
	clear_content()
	content.set_meta("choices", false)
	var beat: Dictionary = runner.next()
	if beat.has("end"):
		if not runner.error.is_empty():
			message("劇本讀取失敗", runner.error)
			return
		state.day += 1
		toast.text = "學會桑梓拳 · 時間過去一天。現在可以找石頭切磋，或去井邊練功。"
		close_modal()
	elif beat.has("choices"):
		content.set_meta("choices", true)
		heading("你會怎麼做？")
		for choice in beat.choices:
			button(choice.text, func(): runner.choose(choice); advance_dialogue())
	else:
		heading(NAMES.get(beat.speaker, beat.speaker))
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 20)
		content.add_child(row)
		var portrait := CharacterPreview.new()
		portrait.show_pixel = false
		portrait.custom_minimum_size = Vector2(200, 245)
		portrait.look = state.appearance.duplicate(true)
		portrait.traits = state.duplicate(true)
		portrait.gender = state.player_gender
		portrait.age = game_age()
		row.add_child(portrait)
		var line := Label.new()
		line.text = "鄭" + state.player_given + "\n\n" + beat.text
		line.custom_minimum_size.x = 650
		line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		line.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(line)
		button("繼續  ↵", advance_dialogue)
	refresh()

func train() -> void:
	if state.trained:
		return
	state.trained = true
	state.day += 3
	state.stat_liliang += 2
	state.stat_yizhi += 1
	toast.text = "練功三天 · 力量 +2 · 意志 +1。"
	close_modal()

func start_battle() -> void:
	mode = "battle"
	hp = 40 + int(state.stat_yizhi / 4)
	enemy_hp = 48
	momentum = 0
	opening = false
	turn = 0
	battle_log = "石頭挽起袖子。看清動作，再出手。"
	show_battle()

func show_battle() -> void:
	clear_content()
	heading("切磋 · 鄭%s 對 石頭" % state.player_given)
	heading("氣血 %d     ／     石頭 %d     ·     氣勢 %d" % [hp, enemy_hp, momentum], true)
	var intents := ["蓄力重拳 → 架招，等他收招", "架招反擊 → 佯攻，誘他出手", "直拳搶攻 → 桑梓拳迎擊"]
	paragraph("行動：你 → 石頭 → 你\n石頭意圖：" + ("破綻！現在可免費乘勢追擊。" if opening else intents[turn % 3]))
	paragraph(battle_log)
	if opening:
		button("乘勢追擊 · 額外一拳", func(): battle_action("follow"))
	else:
		var row := HBoxContainer.new()
		content.add_child(row)
		button("桑梓拳 · 迎擊", func(): battle_action("attack"), row)
		button("架招 · 守勢", func(): battle_action("guard"), row)
		button("佯攻 · 誘敵", func(): battle_action("feint"), row)
	button("認輸 · 結束切磋", func(): finish_battle(false))

func battle_action(action: String) -> void:
	if mode != "battle":
		return
	var damage := 6 + int(state.stat_liliang / 5)
	if opening:
		if action != "follow":
			return
		enemy_hp = maxi(0, enemy_hp - damage - 4 - int(momentum / 3))
		opening = false
		momentum = maxi(0, momentum - 3)
		battle_log = "你抓住破綻，再進一拳！石頭退了兩步。"
		turn += 1
	else:
		var counters := ["guard", "feint", "attack"]
		if action == counters[turn % 3]:
			momentum += 3
			opening = true
			enemy_hp = maxi(0, enemy_hp - damage)
			battle_log = "拆招成功！石頭失了重心，露出破綻。你獲得一次乘勢行動。"
		else:
			var dealt := 3 if action == "guard" else damage
			enemy_hp = maxi(0, enemy_hp - dealt)
			var received := 6 if action == "guard" else 12
			hp = maxi(0, hp - received)
			battle_log = "你造成 %d 傷害，卻沒拆開他的招，受到 %d 傷害。" % [dealt, received]
			turn += 1
	if hp <= 0:
		finish_battle(false)
	elif enemy_hp <= 0:
		finish_battle(true)
	else:
		show_battle()

func finish_battle(won: bool) -> void:
	state.day += 1
	state.duels += 1
	state.res_shi_tou = mini(100, state.res_shi_tou + (5 if won else 2))
	state.aff_shi_tou = mini(100, state.aff_shi_tou + 2)
	state.last_result = "勝" if won else "負"
	message("切磋結束 · " + state.last_result, ("石頭揉著手腕：「今天算你厲害。明天再來！」" if won else "石頭伸手拉你起來：「站穩了再打。可別說我欺負你。」") + "\n過去一天。石頭敬重 +%d、好感 +2。\n可到院門回顧，或留在院子繼續練習。" % (5 if won else 2))

func show_summary() -> void:
	mode = "message"
	clear_content()
	heading("院門外，是江湖")
	paragraph("開蒙：%s\n井邊練功：%s\n石頭切磋：%d 場，最近結果：%s\n已經過 %d 天。" % ["完成" if state.flag_ev_home_001_done else "尚未完成", "完成" if state.trained else "尚未練習", state.duels, state.last_result if state.last_result != "" else "未交手", state.day - 1])
	paragraph("" if state.duels == 0 else "父親的話、石頭的拳，都已留下痕跡。初步體驗到此；你仍可回院練習。")
	button("存檔", save_game)
	button("回到院子", close_modal)
	button("重新開始", show_title)

func save_game() -> void:
	if mode not in ["world", "message"]:
		toast.text = "請先完成對話或切磋，再存檔。"
		return
	var data := {"version": 3, "state": state, "position": [player.x, player.y]}
	var file := FileAccess.open(SAVE_PATH + ".tmp", FileAccess.WRITE)
	if file == null:
		toast.text = "存檔失敗，請檢查儲存權限。"
		return
	file.store_string(JSON.stringify(data))
	file.close()
	var result := DirAccess.rename_absolute(SAVE_PATH + ".tmp", SAVE_PATH)
	toast.text = "已存檔 · 元年第 %d 天。" % state.day if result == OK else "存檔失敗，原存檔已保留。"

func load_game() -> void:
	if mode in ["dialogue", "battle", "creator"]:
		toast.text = "請先完成對話或切磋，再讀檔。"
		return
	if not FileAccess.file_exists(SAVE_PATH):
		toast.text = "還沒有存檔。"
		return
	var data: Variant = migrate_save(JSON.parse_string(FileAccess.get_file_as_string(SAVE_PATH)))
	if not valid_save(data):
		toast.text = "存檔格式損壞，未載入。"
		return
	state = data.state
	state.appearance = Appearance.canonical(state.appearance)
	if state.appearance.bust == Appearance.SPECIAL_BUST_INDEX:
		state.appearance.bust = Appearance.GENERAL_BUST_IDS.back()
	player = Vector2(float(data.position[0]), float(data.position[1]))
	close_modal()
	toast.text = "已讀檔 · 元年第 %d 天。" % state.day

func migrate_save(data: Variant) -> Variant:
	if data is Dictionary and data.get("version") in [1, 2] and data.get("state") is Dictionary:
		var migrated: Dictionary = data.duplicate(true)
		migrated.version = 3
		if data.version == 1:
			migrated.state["appearance"] = Appearance.defaults()
		elif migrated.state.get("appearance") is Dictionary:
			var old: Dictionary = migrated.state.appearance
			var old_keys := ["hair", "body", "outfit", "skin", "hair_color", "cloth_color", "accent_color"]
			var old_limits := [5, 3, 3, 5, 6, 6, 6]
			for i in range(old_keys.size()):
				var value: Variant = old.get(old_keys[i])
				if not (value is int or value is float) or not is_finite(float(value)) or value != int(value) or value < 0 or value >= old_limits[i]:
					return null
			migrated.state.appearance = Appearance.upgrade(old)
			if int(old.body) == 2:
				migrated.state.appearance.body = 4
		return migrated
	return data

func valid_save(data: Variant) -> bool:
	if not data is Dictionary or data.get("version") != 3 or not data.get("state") is Dictionary:
		return false
	var saved: Dictionary = data.state
	if not Appearance.valid(saved.get("appearance")):
		return false
	for key in defaults():
		if not saved.has(key):
			return false
		var expected: Variant = defaults()[key]
		if expected is String and not saved[key] is String:
			return false
		if expected is bool and not saved[key] is bool:
			return false
		if expected is int and (not (saved[key] is float or saved[key] is int) or not is_finite(float(saved[key])) or saved[key] != int(saved[key])):
			return false
	if saved.day < 1 or saved.duels < 0 or saved.player_given.length() > 8 or saved.player_given.is_empty() or saved.player_gender not in ["male", "female"]:
		return false
	var pos: Variant = data.get("position")
	if not pos is Array or pos.size() != 2:
		return false
	for number in pos:
		if not (number is int or number is float) or not is_finite(float(number)):
			return false
	var point := Vector2(float(pos[0]), float(pos[1]))
	if not Rect2(65, 170, 800, 405).has_point(point):
		return false
	for obstacle in obstacles:
		if obstacle.grow(12).has_point(point):
			return false
	return true

func text_on_map(at: Vector2, text_value: String, color := CREAM, size_value := 17) -> void:
	draw_string(font, at, text_value, HORIZONTAL_ALIGNMENT_LEFT, -1, size_value, color)

func game_age() -> int:
	return 8 + int((state.day - 1) / 365)

func person(at: Vector2, color: Color, name_value: String) -> void:
	draw_ellipse_shadow(at)
	draw_style_box(body_style(color), Rect2(at + Vector2(-10, -24), Vector2(20, 28)))
	draw_circle(at + Vector2(0, -33), 10, Color("d6b48b"))
	draw_arc(at + Vector2(0, -35), 9, PI, TAU, 10, Color("242725"), 5)
	draw_line(at + Vector2(-5, 4), at + Vector2(-6, 11), Color("252b29"), 5)
	draw_line(at + Vector2(5, 4), at + Vector2(6, 11), Color("252b29"), 5)
	text_on_map(at + Vector2(-20, -52), name_value, CREAM, 16)

func body_style(color: Color) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = color
	style.set_corner_radius_all(4)
	return style

func draw_ellipse_shadow(at: Vector2) -> void:
	draw_set_transform(at, 0, Vector2(1.5, 0.5))
	draw_circle(Vector2.ZERO, 12, Color(0, 0, 0, 0.2))
	draw_set_transform(Vector2.ZERO)

func _draw() -> void:
	if font == null:
		return
	draw_rect(Rect2(32, 140, 865, 465), Color("3d5145"))
	draw_rect(Rect2(53, 160, 824, 427), Color("a19370"))
	for x in range(60, 880, 40):
		for y in range(165, 590, 38):
			draw_line(Vector2(x, y), Vector2(x + 25, y + 2), Color("aa9d7c"), 1)
	draw_rect(Rect2(290, 295, 300, 285), Color("b5a380"))
	for y in range(306, 580, 30):
		draw_line(Vector2(295, y), Vector2(585, y), Color("a18e70"))
	for obstacle in obstacles:
		draw_rect(obstacle, Color("695a47"))
		draw_rect(Rect2(obstacle.position + Vector2(-9, -18), Vector2(obstacle.size.x + 18, 32)), Color("2d4140"))
		draw_line(obstacle.position + Vector2(-10, 14), obstacle.position + Vector2(obstacle.size.x + 10, 14), GOLD, 3)
	draw_rect(Rect2(228, 219, 52, 77), Color("392f28"))
	text_on_map(Vector2(222, 210), "鄭 家", GOLD, 22)
	text_on_map(Vector2(730, 248), "柴房", CREAM)
	draw_arc(Vector2(365, 350), 49, 0, TAU, 48, Color("d5c49d"), 2)
	draw_circle(npcs.well, 28, Color("777a6a"))
	draw_circle(npcs.well, 18, Color("273f40"))
	text_on_map(Vector2(125, 464), "井邊 · 練功", CREAM)
	draw_line(Vector2(433, 587), Vector2(515, 587), Color("e9d3a2"), 6)
	text_on_map(Vector2(433, 563), "院門", Color("413a2c"))
	# 槐樹的樹蔭與樹幹，作為院落的視覺重心。
	draw_line(Vector2(630, 251), Vector2(634, 324), Color("554b38"), 17)
	for leaf in [Vector2(600, 226), Vector2(642, 210), Vector2(678, 240), Vector2(624, 260)]:
		draw_circle(leaf, 42, Color("506d4f"))
	person(npcs.father, Color("597585"), "父親")
	person(npcs.stone, Color("99734d"), "石頭")
	text_on_map(player + Vector2(-10, -62), "你", CREAM, 16)
	if mode == "world" and nearest() != "":
		draw_arc(npcs[nearest()] + Vector2(0, 4), 36, 0, TAU, 40, GOLD, 2)
