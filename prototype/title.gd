extends Control
const Street = preload("res://street.gd")
var content: VBoxContainer
var name_input: LineEdit
var status: Label
var continue_button: Button
var navigate := true
var page := "login"
var legacy_path := "user://huaixia_scene_v1.json"

func style(color: Color, padding := 16) -> StyleBoxFlat:
	var result := StyleBoxFlat.new()
	result.bg_color = color
	result.border_color = Color("82734e")
	result.set_border_width_all(1)
	result.set_corner_radius_all(5)
	result.content_margin_left = padding
	result.content_margin_right = padding
	result.content_margin_top = padding
	result.content_margin_bottom = padding
	return result

func _ready() -> void:
	get_tree().auto_accept_quit = true
	get_window().min_size = Vector2i(960, 600)
	get_window().title = "槐里初探 · 初探篇"
	var font := SystemFont.new()
	font.font_names = PackedStringArray(["Microsoft JhengHei", "Noto Sans CJK TC", "Microsoft YaHei"])
	theme = Theme.new()
	theme.default_font = font
	theme.default_font_size = 18
	theme.set_color("font_color", "Label", Color("e7dfc8"))
	for state in ["normal", "hover", "pressed", "focus"]:
		theme.set_stylebox(state, "Button", style(Color("345643") if state == "hover" else Color("1d382d"), 12))
		theme.set_color("font_color", "Button", Color("eee3cc"))
	theme.set_stylebox("normal", "LineEdit", style(Color("12271f"), 14))
	var background := TextureRect.new()
	background.texture = load("res://art/street-v1/inn-courtyard.png")
	background.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	background.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(background)
	var shade := ColorRect.new()
	shade.color = Color(0.015, 0.045, 0.035, 0.66)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(shade)
	var ribbon := ColorRect.new()
	ribbon.position = Vector2(62, 125)
	ribbon.size = Vector2(4, 222)
	ribbon.color = Color("b49a64")
	add_child(ribbon)
	label_at("江 湖 初 見", Vector2(88, 126), 18, Color("c6b17b"))
	label_at("槐里初探", Vector2(82, 164), 76, Color("f4e7c7"))
	label_at("初探篇 · 驛路有人情", Vector2(90, 275), 26, Color("d8c499"))
	label_at("一封信，幾場交鋒。\n從槐下驛，走出你的第一程江湖。", Vector2(91, 366), 21, Color("d1d9cc"))
	label_at("探索  /  識人  /  拆招  /  並肩", Vector2(91, 534), 18, Color("b8c7b7"))
	label_at("初步遊戲 v0.4  ·  渡口美術重製", Vector2(73, 730), 14, Color("b5baa6"))
	var panel := PanelContainer.new()
	panel.position = Vector2(800, 83)
	panel.custom_minimum_size = Vector2(402, 634)
	panel.add_theme_stylebox_override("panel", style(Color(0.035, 0.075, 0.06, 0.96), 26))
	add_child(panel)
	content = VBoxContainer.new()
	content.add_theme_constant_override("separation", 13)
	panel.add_child(content)
	if GameSession.player_name.is_empty(): show_login()
	else: show_home()

func label_at(text: String, at: Vector2, size: int, color: Color) -> void:
	var label := Label.new()
	label.text = text
	label.position = at
	label.add_theme_font_size_override("font_size", size)
	label.add_theme_color_override("font_color", color)
	add_child(label)

func clear_card(title: String) -> void:
	for child in content.get_children():
		content.remove_child(child)
		child.queue_free()
	var heading := Label.new()
	heading.text = title
	heading.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	heading.custom_minimum_size.x = 344
	heading.add_theme_font_size_override("font_size", 29)
	heading.add_theme_color_override("font_color", Color("d2b47d"))
	content.add_child(heading)

func text_line(value: String, height := 0) -> Label:
	var label := Label.new()
	label.text = value
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.custom_minimum_size = Vector2(344, height)
	content.add_child(label)
	return label

func button(value: String, action: Callable) -> Button:
	var item := Button.new()
	item.text = value
	item.custom_minimum_size.y = 47
	item.pressed.connect(func():
		GameSession.tone()
		action.call())
	content.add_child(item)
	return item

func show_login() -> void:
	page = "login"
	clear_card("登入江湖")
	text_line("取個名號，記下你的這一程。\n本機登入，不需要密碼。", 92)
	name_input = LineEdit.new()
	name_input.name = "PlayerName"
	name_input.max_length = 12
	name_input.placeholder_text = "請輸入名號（1～12 字）"
	name_input.text = GameSession.last_name
	name_input.custom_minimum_size.y = 50
	name_input.text_submitted.connect(func(_value: String): submit_login())
	content.add_child(name_input)
	status = text_line(GameSession.flash, 84)
	GameSession.flash = ""
	button("登入 · 進入江湖", submit_login)
	button("操作說明", show_help)
	button("遊戲設定", show_settings)
	button("離開遊戲", func(): get_tree().quit())
	name_input.grab_focus()

func submit_login() -> void:
	if not GameSession.valid_name(name_input.text.strip_edges()):
		status.text = "請輸入 1～12 字的名號，避免換行與控制字元。"
		return
	if not GameSession.login(name_input.text):
		status.text = "無法儲存本機玩家資料，請檢查儲存空間。"
		return
	show_home()

func read_slot(path: String = "") -> Dictionary:
	if path.is_empty(): path = GameSession.active_save_path()
	if not FileAccess.file_exists(path): return {}
	var parser := JSON.new()
	if parser.parse(FileAccess.get_file_as_string(path)) != OK: return {}
	var validator := Street.new()
	var valid: bool = validator.valid_save(parser.data)
	validator.free()
	return parser.data if valid else {}

func show_home() -> void:
	page = "home"
	clear_card("行旅 · " + GameSession.player_name)
	var saved := read_slot()
	var slot_text := "尚無行程記錄，從這一站開始。"
	if not saved.is_empty():
		slot_text = "第 %d 日 · 銅錢 %d 文\n%s" % [saved.state.day, saved.state.money, "初探篇已完成 · 可繼續自由行走" if saved.state.get("completed", 0) == 1 else "旅程尚在路上"]
		if saved.get("location", "inn") == "ferry": slot_text = "河畔渡口 · " + slot_text
	elif FileAccess.file_exists(GameSession.active_save_path()): slot_text = "存檔無法讀取。可重新開始，或保留檔案後檢查。"
	status = text_line(slot_text, 76)
	if not GameSession.flash.is_empty():
		status.text = GameSession.flash
		GameSession.flash = ""
	continue_button = button("繼續旅程", func(): enter_game("continue"))
	continue_button.disabled = saved.is_empty()
	button("開始新旅程", request_new_game)
	if saved.is_empty() and not read_slot(legacy_path).is_empty():
		button("匯入既有試玩進度", import_legacy)
	button("操作說明", show_help)
	button("遊戲設定", show_settings)
	button("切換玩家", func():
		GameSession.logout()
		show_login())
	button("離開遊戲", func(): get_tree().quit())
	if not continue_button.disabled: continue_button.grab_focus()

func request_new_game() -> void:
	if not FileAccess.file_exists(GameSession.active_save_path()):
		enter_game("new")
		return
	page = "confirm_new"
	clear_card("重新啟程？")
	text_line("新的旅程會覆蓋此名號的既有進度。\n\n其他玩家的存檔不受影響。", 200)
	button("確認 · 開始新旅程", func(): enter_game("new"))
	button("保留進度 · 返回", show_home)

func enter_game(action: String) -> void:
	if GameSession.player_name.is_empty(): return
	if action == "continue" and read_slot().is_empty():
		show_home()
		return
	GameSession.launch_request = action
	if navigate: get_tree().change_scene_to_file("res://street.tscn")

func import_legacy() -> void:
	var saved := read_slot(legacy_path)
	if saved.is_empty() or FileAccess.file_exists(GameSession.active_save_path()): return
	var path := GameSession.active_save_path()
	var file := FileAccess.open(path + ".tmp", FileAccess.WRITE)
	if file == null:
		status.text = "匯入未成功，請檢查儲存空間。"
		return
	file.store_string(JSON.stringify(saved))
	file.close()
	if DirAccess.rename_absolute(path + ".tmp", path) != OK:
		status.text = "匯入未成功；原試玩進度仍保留。"
		return
	show_home()
	status.text = "已複製既有試玩進度，原檔仍保留。"

func return_home() -> void:
	if GameSession.player_name.is_empty(): show_login()
	else: show_home()

func show_help() -> void:
	page = "help"
	clear_card("初探指南")
	text_line("① 向掌櫃接信，交給刀客，再回報。\n② 向刀客切磋，贏得一次勝利。\n③ 告示牌接合練，到驛站東口參戰並領賞。\n④ 前往河畔渡口，到碼頭登船完成。\n\nWASD／方向鍵：移動\n點地面：前往；點人物：交談\nE：互動　I：背包　J：任務\nC：人物　Esc：選單\nF5：存檔　F9：讀檔\n\n單挑先看意圖，拆招後乘勢追擊。\n隊伍戰用藥、換位、替補均消耗行動。", 434)
	button("返回", return_home)

func show_settings() -> void:
	page = "settings"
	clear_card("遊戲設定")
	GameSession.settings_controls(content, return_home)
