extends Node2D

var game: Node

func _draw() -> void:
	if game == null:
		return
	var gold := Color("e4c38d")
	var names := {"hostess": "掌櫃", "blade": "渡口刀客", "board": "告示牌", "exit": "往渡口", "return": "回槐下驛", "boat": "渡船", "cargo": "貨箱", "herb": "藥草籃", "water": "江畔"}
	for key in game.points:
		var point: Vector2 = game.points[key]
		if key == "board":
			draw_line(point + Vector2(-17, -26), point + Vector2(-20, 0), Color("554334"), 4)
			draw_line(point + Vector2(17, -26), point + Vector2(20, 0), Color("554334"), 4)
			draw_rect(Rect2(point + Vector2(-25, -50), Vector2(50, 36)), Color("604b35"))
			draw_rect(Rect2(point + Vector2(-18, -46), Vector2(36, 27)), Color("c7b58b"))
			for y in range(3):
				draw_line(point + Vector2(-11, -40 + y * 7), point + Vector2(11, -40 + y * 7), Color("6f634b"), 1)
		var active: bool = game.nearest() == key
		if active:
			draw_arc(point + Vector2(0, 2), 29, 0, TAU, 40, gold, 1.5, true)
		var at := point + Vector2(-34, -123 if key in ["hostess", "blade"] else -44)
		draw_style_box(game.box(Color(0.07, 0.12, 0.10, 0.83), Color(0.5, 0.48, 0.33, 0.6), 5, 5), Rect2(at - Vector2(9, 21), Vector2(88 if key == "blade" else 78, 30)))
		draw_string(game.font, at, names[key], HORIZONTAL_ALIGNMENT_LEFT, -1, 16, gold if active else Color("e9e0c9"))
		if key == game.quest_target():
			var y: float = point.y - (160 if key in ["hostess", "blade"] else 83) + sin(game.elapsed * 2.6) * 3
			draw_colored_polygon(PackedVector2Array([Vector2(point.x, y - 7), Vector2(point.x + 5, y), Vector2(point.x, y + 7), Vector2(point.x - 5, y)]), gold)
	if game.path.size() > 0 and game.mode == "world":
		var destination: Vector2 = game.path[-1]
		draw_arc(destination, 9, 0, TAU, 24, Color(0.95, 0.83, 0.56, 0.8), 1.4, true)
		for x in [-1, 1]:
			draw_line(destination + Vector2(x * 14, 0), destination + Vector2(x * 20, 0), gold, 1)
	# 微小浮塵讓庭院保有呼吸感。
	for i in range(18):
		var at := Vector2(140 + fmod(i * 91.7 + game.elapsed * (3 + i % 3), 1000), 220 + fmod(i * 63.3 + sin(game.elapsed * 0.4 + i) * 20, 390))
		draw_circle(at, 1.0 + float(i % 2) * 0.3, Color(1.0, 0.88, 0.57, 0.12 + sin(game.elapsed + i) * 0.06))
