extends SceneTree
## 黑風坡戰鬥 Demo（程式繪製版）自動對戰測試。
## Godot --headless --path . --script canvas_combat_test.gd
## 移除 --headless 並加上 `-- --screenshots` 可輸出畫面到 artifacts/canvas-combat/。
## 加上 `-- --seeds=N` 連打 N 場不同亂數。

var failures := 0
var screenshots := false
var shots := {}
var encounter := "heifeng"

func check(value: bool, text: String) -> void:
	if not value:
		failures += 1
		push_error(text)

func _initialize() -> void:
	screenshots = "--screenshots" in OS.get_cmdline_user_args()
	call_deferred("run")

func capture(name: String) -> void:
	if not screenshots or shots.has(name):
		return
	shots[name] = true
	for i in range(3):
		await process_frame
	await RenderingServer.frame_post_draw
	var dir := "res://artifacts/canvas-combat/" + encounter
	DirAccess.make_dir_recursive_absolute(dir)
	root.get_texture().get_image().save_png(dir + "/" + name + ".png")

func pause(sec: float) -> void:
	await create_timer(sec).timeout

func skill(id: String, target) -> Dictionary:
	return {"kind": "skill", "sk": id, "target": target}

func usable_on(game, a, id: String, t) -> bool:
	return id in a.skills and game.can_use(a, id) and game.valid_targets(a, game.SK[id]).has(t)

func weakest(arr: Array):
	var best = null
	for u in arr:
		if best == null or u.hp < best.hp:
			best = u
	return best

## 簡單的出招策略：讀意圖、留氣勢招架、收破綻
func affordable(game, a, id: String, t) -> bool:
	# 花掉氣勢後至少留 1 點，好招架；收破綻的重招例外
	var sk: Dictionary = game.SK[id]
	var keep := 0 if id in ["split", "snow"] else 1
	return usable_on(game, a, id, t) and a.mo - int(sk.get("cost", 0)) >= keep

func decide(game) -> Dictionary:
	var a = game.pending_actor
	var boss = game.get_unit("boss")
	var in_chain: bool = game.chain != null and game.chain.len > 0
	var en: Array = game.enemies()
	var melee: Array = game.melee_targets()
	for id in ["cut", "xiujian"]:
		if boss.alive and boss.charging and usable_on(game, a, id, boss):
			return skill(id, boss)
	if not in_chain and a.hp < a.maxhp * 0.35 and game.items > 0:
		return {"kind": "item", "target": a}
	if not in_chain and a.mp < 15:
		return {"kind": "focus", "art": game._triggerable_arts(a)[0]}
	if game.all_broken():
		# 全場破綻：不耗氣勢，傾勢收尾
		var fin: String = {"hero": "split", "shen": "snow", "qi": "plum"}[a.id]
		if game.can_use(a, fin):
			var tgt = null if fin == "plum" else weakest(game.valid_targets(a, game.SK[fin]))
			return {"kind": "skill", "sk": fin, "target": tgt, "pour": a.mo > 0}
	if a.id == "qi":
		if not boss.revealed and game.can_use(a, "read") and not in_chain:
			return skill("read", null)
		if game.can_use(a, "plum") and en.size() >= 3 and a.mo >= 3:
			return skill("plum", null)
		var broken: Array = en.filter(func(e): return e.broken > 0)
		return skill("stone", weakest(broken) if not broken.is_empty() else weakest(en))
	var finisher: String = "split" if a.id == "hero" else "snow"
	var basic: String = "slash" if a.id == "hero" else "stab"
	for t in melee:
		if t.broken > 0 and affordable(game, a, finisher, t):
			return skill(finisher, t)
	if a.id == "shen":
		for t in melee:
			if t.broken > 0 and affordable(game, a, "triple", t):
				return skill("triple", t)
	if boss.alive and boss.stance and melee.has(boss):
		if usable_on(game, a, "pierce", boss):
			return skill("pierce", boss)
		var others: Array = melee.filter(func(e): return e != boss)
		if not others.is_empty():
			return skill(basic, weakest(others))
		return {"kind": "focus", "art": game._triggerable_arts(a)[0]}
	if a.id == "hero" and not in_chain and a.mo >= 2 and boss.alive and melee.has(boss) and affordable(game, a, "kaishan", boss):
		return skill("kaishan", boss)
	var broken_targets: Array = melee.filter(func(e): return e.broken > 0)
	if not broken_targets.is_empty():
		return skill(basic, weakest(broken_targets))
	if a.id == "shen" and melee.has(boss):
		return skill(basic, boss)
	return skill(basic, weakest(melee))

func decide_chain(game) -> Dictionary:
	var all_broken: bool = game.enemies().all(func(e): return e.broken > 0)
	if all_broken:
		for a in game.allies():
			if a.id != "qi" and a.mo >= 3:
				return {"kind": "ally", "unit": a}
		if game.enemies().size() >= 2:
			return {"kind": "siege"}
	var last = game.chain.last
	var lt = game.get_unit(last.tid) if last != null else null
	for a in game.allies():
		if lt != null and lt.alive and lt.broken > 0 and game._opp(last.el, a.el):
			return {"kind": "ally", "unit": a}
	return {"kind": "ally", "unit": game.allies()[0]}

func play_one(seed_value: int) -> Dictionary:
	seed(seed_value)
	var game = load("res://canvas_boss_demo.tscn" if encounter == "iron" else "res://canvas_combat_demo.tscn").instantiate()
	game.auto_start = false
	root.add_child(game)
	await process_frame
	check(game.allies().size() == 3 and game.enemies().size() == (1 if encounter == "iron" else 4), "Sides wrong")
	check(not game.get_unit("boss").intent.is_empty(), "Boss has no opening intent")
	game.speed = 3.0 if screenshots else 10.0
	await capture("00-opening")
	game.start_battle()
	var frames := 0
	while not game.over and frames < 20000:
		frames += 1
		await pause(0.01)
		var boss = game.get_unit("boss")
		if boss.charging:
			await capture("03-boss-charging")
		if game.enemies().any(func(e): return e.broken > 0):
			await capture("05-broken")
		if game.stats.reson > 0:
			await capture("07-resonance")
		match game.waiting_for:
			"action":
				if not shots.has("01-menu"):
					await capture("01-menu")
				if game.all_broken():
					await capture("12-free-menu")
				var c := decide(game)
				if c.kind == "skill" and c.target != null and not shots.has("02-targeting") and screenshots:
					var actor = game.pending_actor
					game._use_skill(actor, c.sk, game.chain)
					await capture("02-targeting")
				game.submit(c)
			"chain":
				await capture("04-chain")
				game.submit(decide_chain(game))
			"fate":
				await capture("06-fate")
				game.submit({"kind": "fate", "fate": "spare", "remember": true})
			"yield":
				game.submit({"kind": "yield_opt", "id": "beg"})
		if game.stats.parry > 0:
			await capture("08-parry")
		if game.stats.protect > 0:
			await capture("10-protect")
		if game.stats.surge > 0:
			await capture("11-surge")
	check(game.over, "Battle did not finish (seed %d)" % seed_value)
	for i in range(200):
		if game.waiting_for == "end" and game.modal.visible:
			break
		await pause(0.02)
	check(game.modal.visible, "End screen did not open")
	await capture("09-end")
	var won: bool = game.enemies().is_empty() and not game.allies().is_empty()
	var hp_now := 0
	var hp_max := 0
	for u in game.units:
		if u.side == "ally":
			hp_now += u.hp
			hp_max += u.maxhp
	var result := {"seed": seed_value, "won": won, "loss": 1.0 - float(hp_now) / hp_max, "stats": game.stats.duplicate(), "ally_hp": game.allies().map(func(a): return "%s %d/%d" % [a.name, a.hp, a.maxhp])}
	root.remove_child(game)
	game.queue_free()
	await process_frame
	return result

func run() -> void:
	root.size = Vector2i(1280, 800)
	var n := 1
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--seeds="):
			n = int(arg.substr(8))
		if arg.begins_with("--encounter="):
			encounter = arg.substr(12)
	var wins := 0
	var loss_sum := 0.0
	var hero_sum := 0
	var totals := {"parry": 0, "parry_break": 0, "protect": 0, "pour": 0, "surge": 0, "free": 0}
	for i in range(n):
		var r := await play_one(1000 + i)
		print(r)
		if r.won:
			wins += 1
		loss_sum += r.loss
		hero_sum += r.stats.hero_actions
		for k in totals:
			totals[k] += r.stats[k]
	print("[%s] wins %d/%d, avg hp loss %.0f%%, avg hero actions %.1f, totals %s" % [encounter, wins, n, loss_sum / n * 100.0, float(hero_sum) / n, totals])
	check(totals.parry > 0, "Parry never triggered")
	if n >= 5:
		check(totals.protect > 0, "Protect never triggered in %d battles" % n)
	print("canvas combat test: ", "OK" if failures == 0 else "FAILED %d" % failures)
	quit(1 if failures > 0 else 0)
