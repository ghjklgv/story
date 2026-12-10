extends VBoxContainer

signal changed
const Appearance = preload("res://appearance.gd")
const CharacterPreview = preload("res://character_preview.gd")
const PROFILES := ["跟隨角色性格", "守禮・沉靜", "灑脫・剛烈", "精明・冷淡", "溫厚・重情", "守禮・剛烈・重情"]
const TRAITS := [{}, {"trait_order": -65, "trait_temper": -60}, {"trait_order": 65, "trait_temper": 65}, {"trait_guile": 70, "trait_heart": 60}, {"trait_mercy": -65, "trait_heart": -70}, {"trait_order": -65, "trait_temper": 65, "trait_heart": -70}]
var look := Appearance.defaults()
var source_traits: Dictionary = {}
var selectors: Dictionary = {}
var palettes: Dictionary = {}
var preview: Control
var description: Label
var name_input: LineEdit
var gender_input: OptionButton
var stage: OptionButton
var profile: OptionButton
var is_new := true
var given := "知遠"
var gender := "male"

func _ready() -> void:
	add_theme_constant_override("separation", 10)
	var columns := HBoxContainer.new()
	columns.add_theme_constant_override("separation", 22)
	add_child(columns)
	var left := VBoxContainer.new()
	left.custom_minimum_size.x = 465
	left.add_theme_constant_override("separation", 7)
	columns.add_child(left)
	var captions := HBoxContainer.new()
	left.add_child(captions)
	for title in ["全身立繪", "像素小人"]:
		var caption := Label.new()
		caption.text = title
		caption.modulate = Color("cfaa70")
		if title == "全身立繪":
			caption.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		else:
			caption.custom_minimum_size.x = 130
		captions.add_child(caption)
	preview = CharacterPreview.new()
	preview.custom_minimum_size = Vector2(465, 340)
	left.add_child(preview)
	var rotation := HBoxContainer.new()
	left.add_child(rotation)
	for i in range(4):
		var direction_button := Button.new()
		direction_button.text = ["正面", "右側", "背面", "左側"][i]
		direction_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		direction_button.pressed.connect(func(): preview.facing = i; update_preview())
		rotation.add_child(direction_button)
	var controls := HBoxContainer.new()
	left.add_child(controls)
	stage = OptionButton.new()
	stage.add_item("少年 · 8 歲")
	stage.add_item("成年預覽 · 18 歲")
	stage.selected = 1
	stage.item_selected.connect(func(_i: int): update_preview())
	controls.add_child(stage)
	var walking := CheckButton.new()
	walking.text = "行走"
	walking.toggled.connect(func(on: bool): preview.walking = on; preview.elapsed = 0; update_preview())
	controls.add_child(walking)
	description = Label.new()
	description.custom_minimum_size = Vector2(465, 72)
	description.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	description.add_theme_font_size_override("font_size", 16)
	description.modulate = Color("88b9a5")
	left.add_child(description)
	var right := VBoxContainer.new()
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right.add_theme_constant_override("separation", 9)
	columns.add_child(right)
	var identity := HBoxContainer.new()
	right.add_child(identity)
	var surname := Label.new()
	surname.text = "鄭"
	identity.add_child(surname)
	name_input = LineEdit.new()
	name_input.text = given
	name_input.max_length = 8
	name_input.editable = is_new
	name_input.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	identity.add_child(name_input)
	gender_input = OptionButton.new()
	gender_input.add_item("男")
	gender_input.add_item("女")
	gender_input.selected = 1 if gender == "female" else 0
	gender_input.disabled = not is_new
	gender_input.item_selected.connect(func(_i: int): update_preview())
	identity.add_child(gender_input)
	var tabs := TabContainer.new()
	tabs.custom_minimum_size = Vector2(565, 375)
	right.add_child(tabs)
	var body := tab(tabs, "身材")
	option(body, "體型", "body", Appearance.BODY)
	option(body, "胸型", "bust", Appearance.BUST, Appearance.GENERAL_BUST_IDS)
	option(body, "髮型", "hair", Appearance.HAIR)
	var note := Label.new()
	note.text = "胸型與體型獨立組合。\n成年女性衣物依胸／腰分裁；少年使用少年版。\n預覽年齡不會改變遊戲年齡。"
	note.add_theme_font_size_override("font_size", 16)
	body.add_child(note)
	var equipment := tab(tabs, "穿著裝備")
	option(equipment, "衣服", "outfit", Appearance.OUTFIT)
	option(equipment, "外甲", "armor", Appearance.ARMOR)
	option(equipment, "披風", "cloak", Appearance.CLOAK)
	option(equipment, "兵器", "weapon", Appearance.WEAPON)
	option(equipment, "護腕", "gloves", Appearance.GLOVES)
	option(equipment, "鞋靴", "boots", Appearance.BOOTS)
	var colors := tab(tabs, "配色")
	palette(colors, "髮色", "hair_color", Appearance.HAIRS)
	palette(colors, "膚色", "skin", Appearance.SKINS)
	palette(colors, "衣色", "cloth_color", Appearance.CLOTHES)
	palette(colors, "配色", "accent_color", Appearance.ACCENTS)
	var traits_tab := tab(tabs, "性格穿法")
	profile = OptionButton.new()
	for text in PROFILES:
		profile.add_item(text)
	profile.item_selected.connect(func(_i: int): update_preview())
	traits_tab.add_child(profile)
	var explanation := Label.new()
	explanation.text = "守／狂 → 襟線、束帶與衣襬\n靜／烈 → 肩姿與袖長\n正／詭 → 腰間收納\n情／冷 → 掛飾\n仁／狠 → 衣襬紋邊\n\n多軸可同時生效。\n樣本僅供預覽，實際穿法跟隨遊戲性格。"
	explanation.add_theme_font_size_override("font_size", 16)
	traits_tab.add_child(explanation)
	var tools_row := HBoxContainer.new()
	right.add_child(tools_row)
	for text in ["隨機搭配", "恢復預設"]:
		var action := Button.new()
		action.text = text
		action.pressed.connect(func(): set_look(Appearance.random_look() if text == "隨機搭配" else Appearance.defaults()))
		tools_row.add_child(action)
	update_preview()

func tab(tabs: TabContainer, title: String) -> VBoxContainer:
	var margin := MarginContainer.new()
	margin.name = title
	for side in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 12)
	tabs.add_child(margin)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 7)
	margin.add_child(box)
	return box

func row(parent: Node, title: String) -> HBoxContainer:
	var line := HBoxContainer.new()
	line.custom_minimum_size.y = 40
	line.add_theme_constant_override("separation", 8)
	parent.add_child(line)
	var caption := Label.new()
	caption.text = title
	caption.custom_minimum_size.x = 48
	line.add_child(caption)
	return line

func option(parent: Node, title: String, key: String, options: Array, ids: Array = []) -> void:
	var line := row(parent, title)
	var select := OptionButton.new()
	select.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for id in (range(options.size()) if ids.is_empty() else ids):
		select.add_item(options[id], id)
	select.selected = select.get_item_index(int(look[key]))
	select.item_selected.connect(func(i: int): look[key] = select.get_item_id(i); update_preview(); changed.emit())
	line.add_child(select)
	selectors[key] = select

func palette(parent: Node, title: String, key: String, colors: Array) -> void:
	var line := row(parent, title)
	var group := ButtonGroup.new()
	var buttons: Array = []
	for i in range(colors.size()):
		var swatch := Button.new()
		swatch.custom_minimum_size = Vector2(52, 40)
		swatch.toggle_mode = true
		swatch.button_group = group
		swatch.tooltip_text = title + " · " + str(i + 1)
		for style_name in ["normal", "hover", "pressed", "focus"]:
			var style := StyleBoxFlat.new()
			style.bg_color = Color(colors[i])
			style.set_corner_radius_all(4)
			style.set_border_width_all(3 if style_name in ["pressed", "focus"] else 1)
			style.border_color = Color("e9dfc7") if style_name in ["pressed", "focus"] else Color("6b7a70")
			swatch.add_theme_stylebox_override(style_name, style)
		swatch.button_pressed = i == int(look[key])
		swatch.pressed.connect(func(): look[key] = i; update_preview(); changed.emit())
		line.add_child(swatch)
		buttons.append(swatch)
	palettes[key] = buttons

func set_look(value: Dictionary) -> void:
	look = Appearance.upgrade(value)
	if look.bust == Appearance.SPECIAL_BUST_INDEX:
		look.bust = Appearance.GENERAL_BUST_IDS.back()
	for key in selectors:
		selectors[key].selected = selectors[key].get_item_index(int(look[key]))
	for key in palettes:
		for i in range(palettes[key].size()):
			palettes[key][i].set_pressed_no_signal(i == int(look[key]))
	update_preview()
	changed.emit()

func update_preview() -> void:
	if not is_instance_valid(profile):
		return
	var traits := source_traits.duplicate(true)
	if profile.selected > 0:
		traits.merge(TRAITS[profile.selected], true)
	var preview_gender := "female" if gender_input.selected == 1 else "male"
	var age := 18 if stage.selected == 1 else 8
	preview.look = look.duplicate(true)
	preview.gender = preview_gender
	preview.age = age
	preview.traits = traits
	preview.queue_redraw()
	var model := Appearance.resolve(look, traits, preview_gender, age)
	description.text = model.description + ("\n成年預覽：不改變目前八歲的遊戲角色。" if age == 18 else "\n少年版：保留成年身材設定，當下使用少年輪廓。")
	selectors.bust.disabled = preview_gender != "female" or age < 18
