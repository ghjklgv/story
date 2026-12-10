extends SceneTree

func _initialize():
	call_deferred("run")

func run():
	var game = preload("res://duel.tscn").instantiate()
	root.add_child(game)
	await process_frame
	if not game.buttons[2].disabled:
		push_error("重招未鎖定")
		quit(1)
		return
	for expected in ["win","lose","draw"]:
		game.reset()
		var choices := 0
		while game.result=="" and choices<25:
			var i := 0
			if expected!="lose":
				i = (2 if expected=="win" else 0) if game.broken else 1
			var previous_turn = game.turn
			var previous_hp = game.hp
			var follow_up = game.broken
			if game.buttons[i].disabled or (follow_up and not game.buttons[1].disabled):
				push_error("選單與破綻狀態不符")
				quit(1)
				return
			game.buttons[i].pressed.emit()
			game.play(i)
			while game.busy:
				await process_frame
			if (game.broken and game.turn!=previous_turn) or (follow_up and game.hp!=previous_hp):
				push_error("乘勢時機錯誤")
				quit(1)
				return
			if choices==0 and i==1 and [game.hp,game.stagger,game.momentum,game.enemy_hp]!=[55,3,1,59]:
				push_error("低肩撲來時的格擋反推錯誤")
				quit(1)
				return
			choices+=1
		if game.result!=expected or not game.again.visible:
			push_error("結算錯誤 %s / %s" % [expected,game.result])
			quit(1)
			return
	game.again.pressed.emit()
	if game.turn!=1 or game.hp!=game.MAX_HP or game.result!="":
		quit(1)
		return
	print("PASS: win, loss, draw, resource lock, duplicate input and replay")
	quit()
