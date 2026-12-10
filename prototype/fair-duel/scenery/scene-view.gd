extends Node3D

func _unhandled_key_input(event: InputEvent) -> void:
	if get_tree().current_scene != self: return
	if event is InputEventKey and event.pressed and not event.echo and event.keycode==KEY_TAB:
		if $Overview.current: $ClearingView.make_current()
		else: $Overview.make_current()
		get_viewport().set_input_as_handled()
