extends Control

var game: Node

func _draw() -> void:
	if game == null:
		return
	var factor := Vector2(160.0 / 1280, 94.0 / 800)
	var offset := Vector2(12, 8)
	draw_rect(Rect2(0, 0, 184, 118), Color("17221d"))
	if game.map_id == "ferry":
		draw_rect(Rect2(12, 8, 160, 94), Color("355c59"))
		var polygon := PackedVector2Array()
		for point in game.floor_polygon: polygon.append(offset + point * factor)
		draw_colored_polygon(polygon, Color("8f825f"))
	else:
		draw_rect(Rect2(17, 16, 57, 33), Color("3c4a3b"))
		draw_rect(Rect2(92, 24, 39, 17), Color("3c4a3b"))
		draw_polyline(PackedVector2Array([Vector2(22, 91), Vector2(85, 65), Vector2(157, 68), Vector2(176, 41)]), Color("7a7254"), 8, true)
	for key in game.points:
		draw_circle(offset + game.points[key] * factor, 3.0, Color("cba46b"))
	draw_circle(offset + game.player * factor, 4.0, Color("b2dfd1"))
	draw_arc(offset + game.player * factor, 7, 0, TAU, 20, Color("668e78"), 1)
