extends "res://canvas_combat_test.gd"
## 戰力差模擬：把敵方「綜合戰力」縮放成我方的 R 倍，看勝率、損血、回合數。
## 戰力以「氣血 × 輸出」計，氣血與攻擊各乘 √R（速度不動，另外處理）。
## 加 --stagger 讓動搖上限也乘 √R。
## Godot --headless --path . --script balance_sim.gd -- --encounter=iron --seeds=20 --ratios=0.6,0.8,1,1.25

var ratio := 1.0
var scale_stagger := false

func play_scaled(seed_value: int) -> Dictionary:
	seed(seed_value)
	var game = load("res://canvas_boss_demo.tscn" if encounter == "iron" else "res://canvas_combat_demo.tscn").instantiate()
	game.auto_start = false
	root.add_child(game)
	await process_frame
	var k := sqrt(ratio)
	for u in game.units:
		if u.side == "enemy":
			u.maxhp = int(round(u.maxhp * k))
			u.hp = u.maxhp
			u.atk *= k
			if scale_stagger:
				u.stagger_max *= k
	game.speed = 60.0
	game.start_battle()
	var frames := 0
	var rounds := 0
	while not game.over and frames < 30000:
		frames += 1
		await pause(0.005)
		match game.waiting_for:
			"action":
				rounds += 1
				game.submit(decide(game))
			"chain":
				game.submit(decide_chain(game))
			"fate":
				game.submit({"kind": "fate", "fate": "spare", "remember": true})
			"yield":
				game.submit({"kind": "yield_opt", "id": "beg"})
	var won: bool = game.enemies().is_empty() and not game.allies().is_empty()
	var hp_now := 0
	var hp_max := 0
	for u in game.units:
		if u.side == "ally":
			hp_now += u.hp
			hp_max += u.maxhp
	var r := {"won": won, "loss": 1.0 - float(hp_now) / hp_max, "acts": game.stats.actions, "done": game.over}
	root.remove_child(game)
	game.queue_free()
	await process_frame
	return r

func run() -> void:
	root.size = Vector2i(1280, 800)
	var n := 10
	var ratios: Array = [0.5, 0.7, 1.0, 1.4, 2.0]
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--seeds="):
			n = int(arg.substr(8))
		if arg.begins_with("--encounter="):
			encounter = arg.substr(12)
		if arg == "--stagger":
			scale_stagger = true
		if arg.begins_with("--ratios="):
			ratios = Array(arg.substr(9).split(",")).map(func(x): return float(x))
	print("encounter,ratio,win_rate,avg_loss_when_win,avg_ally_actions,unfinished")
	for rr in ratios:
		ratio = rr
		var wins := 0
		var loss := 0.0
		var acts := 0
		var undone := 0
		for i in range(n):
			var r := await play_scaled(2000 + i)
			if r.won:
				wins += 1
				loss += r.loss
			acts += r.acts
			if not r.done:
				undone += 1
		print("%s,%.2f,%.0f%%,%.0f%%,%.1f,%d" % [encounter, rr, 100.0 * wins / n, (100.0 * loss / wins) if wins > 0 else 0.0, float(acts) / n, undone])
	quit(0)
