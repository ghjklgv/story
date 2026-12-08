extends "res://street.gd"
var review_mode := true
var review_title: Label
var review_hint: Label

func _ready() -> void:
	super._ready()
	managed_journey = false
	data.minutes = 1080
	apply_map("ferry",Vector2(580,530))
	var layer := CanvasLayer.new()
	layer.layer = 20
	add_child(layer)
	review_title = Label.new()
	review_title.position = Vector2(30,22)
	review_title.theme = theme
	review_title.add_theme_font_size_override("font_size",22)
	review_title.add_theme_color_override("font_color",Color("e1d6ba"))
	review_title.add_theme_color_override("font_outline_color",Color("132027"))
	review_title.add_theme_constant_override("outline_size",6)
	review_title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(review_title)
	review_hint = Label.new()
	review_hint.position = Vector2(30,756)
	review_hint.theme = theme
	review_hint.add_theme_font_size_override("font_size",14)
	review_hint.add_theme_color_override("font_color",Color("c3cbc9"))
	review_hint.add_theme_color_override("font_outline_color",Color("132027"))
	review_hint.add_theme_constant_override("outline_size",5)
	review_hint.text = "WASD 行走   ·   V 原圖對照   ·   右鍵轉鏡頭   ·   滾輪縮放   ·   R 重置   ·   F2 遊戲介面"
	review_hint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(review_hint)
	apply_review_ui()

func apply_review_ui() -> void:
	if not is_instance_valid(screen): return
	for child in screen.get_children():
		if child != overlay: child.visible = not review_mode
	if is_instance_valid(review_title):
		review_title.visible = review_mode
		review_title.text = "河畔薄暮  /  場景美術重製" if hd_enabled and map_id == "ferry" else "原手繪場景  /  對照"
		review_hint.visible = review_mode

func toggle_hd() -> void:
	super.toggle_hd()
	apply_review_ui()

func close_overlay(save_progress := true) -> void:
	super.close_overlay(save_progress)
	apply_review_ui()

func _unhandled_input(event: InputEvent) -> void:
	super._unhandled_input(event)
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_F2:
		review_mode = not review_mode
		apply_review_ui()

func save_game() -> bool:
	show_toast("HD-2D 展示不寫入旅程存檔。",4)
	return false
