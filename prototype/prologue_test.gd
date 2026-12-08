extends SceneTree
## 序章第一章切片自動試玩。
## Godot --headless --path . --script prologue_test.gd
## 移除 --headless 並加上 `-- --screenshots` 輸出畫面到 artifacts/prologue-slice/。
## `-- --seed=N` 換亂數；`-- --choice=last` 對話一律選最後一項（走另一條路）。

var failures := 0
var screenshots := false
var shots := {}
var choice_mode := "first"
var plan := ["train", "bellows", "train", "tea", "school", "market", "fight", "train", "bellows", "water", "tea", "bellows", "school", "market", "train", "fight", "bellows", "stance", "sister", "bellows", "tea", "market", "school", "fight"]
var plan_i := 0
var log_battles: Array = []
var hp_log := {}

func check(v: bool, t: String) -> void:
	if not v:
		failures += 1
		push_error(t)

func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	screenshots = "--screenshots" in args
	for a in args:
		if a.begins_with("--seed="):
			seed(int(a.substr(7)))
		if a == "--choice=last":
			choice_mode = "last"
	call_deferred("run")

func capture(name: String) -> void:
	if not screenshots or shots.has(name):
		return
	shots[name] = true
	for i in range(4):
		await process_frame
	await RenderingServer.frame_post_draw
	DirAccess.make_dir_recursive_absolute("res://artifacts/prologue-slice")
	root.get_texture().get_image().save_png("res://artifacts/prologue-slice/%s.png" % name)

func pause(sec: float) -> void:
	await create_timer(sec).timeout

func act_battle(g) -> void:
	match g.waiting_for:
		"action":
			var a = g.pending_actor
			var b = g.get_unit("boss")
			var c := {"kind": "skill", "sk": "sz_chong", "target": b}
			if g.setup.get("duel", false) and g.dist > 0:
				c = {"kind": "move", "d": -1}
			elif b.charging and g.can_use(a, "sz_jie"):
				c = {"kind": "skill", "sk": "sz_jie", "target": b}
			elif b.broken > 0 and "sz_ding" in a.skills and g.can_use(a, "sz_ding"):
				c = {"kind": "skill", "sk": "sz_ding", "target": b}
			elif a.mo >= 3 and "sz_ding" in a.skills and g.can_use(a, "sz_ding"):
				c = {"kind": "skill", "sk": "sz_ding", "target": b}
			elif a.mo >= 3 and g.can_use(a, "sz_sao"):
				c = {"kind": "skill", "sk": "sz_sao", "target": b}
			g.submit(c)
		"chain":
			g.submit({"kind": "ally", "unit": g.allies()[0]})

func run() -> void:
	root.size = Vector2i(1280, 800)
	var game = load("res://prologue_slice.tscn").instantiate()
	root.add_child(game)
	var frames := 0
	var last_battle = null
	while frames < 60000:
		frames += 1
		await pause(0.005 if not screenshots else 0.02)
		if game.battle != null:
			var g = game.battle
			g.speed = 10.0 if not screenshots else 3.0
			if g != last_battle:
				last_battle = g
				log_battles.append(g.setup.get("title", "?"))
			if not g.units.is_empty() and g.units[0].side == "ally":
				var u = g.units[0]
				hp_log[log_battles.size() - 1] = "%s %d/%d 行動%d" % [g.setup.get("title", "?"), u.hp, u.maxhp, g.stats.hero_actions]
			if g.waiting_for == "action":
				await capture("battle-%s" % g.setup.get("title", "x"))
			act_battle(g)
			continue
		match game.waiting:
			"create":
				await capture("00-create")
				game.input_done.emit({"gender": "female" if choice_mode == "last" else "male", "given": "安", "zi": "子寧", "sister": "禾"})
			"line":
				if game.dlg_scene == "shed":
					await capture("dialogue-shed")
				elif game.speaker_now == "zheng-shouzhuo":
					await capture("dialogue-father")
				game.input_done.emit(null)
			"choice":
				await capture("choice-" + game.dlg_scene)
				var n: int = game.choice_box.get_child_count()
				game.input_done.emit(0 if choice_mode == "first" else n - 1)
			"map":
				await capture("map-" + game.season(game.day))
				var acts: Array = game.available_acts("smithy")
				var pick := ""
				if "tell_han" in acts:
					pick = "tell_han"
				else:
					pick = plan[plan_i % plan.size()]
					plan_i += 1
					if pick == "fight" and not game.S.get("flag_shitou_01_done", false):
						pick = "rest"
					if pick == "train" and game.S.get("ma_sang_zi_quan_layer", 0) >= 3:
						pick = "water"
				game.sel_loc = game.ACTS[pick].loc
				game._refresh_side()
				game.input_done.emit(pick)
			"end":
				await capture("99-end")
				break
	var S: Dictionary = game.S
	print("day=", game.day, " fights=", game.fights, " parry=", game.parry_total, " journal=", game.journal)
	print("battles=", log_battles)
	for k in hp_log:
		print("  ", hp_log[k])
	print("traits heart/mercy/guile/temper/order=", [S.trait_heart, S.trait_mercy, S.trait_guile, S.trait_temper, S.trait_order], " layer=", S.ma_sang_zi_quan_layer, " shitou aff/res=", S.aff_shi_tou, "/", S.res_shi_tou)
	check(game.waiting == "end", "Slice did not reach the end")
	check(S.get("flag_ev_home_001_done", false), "Opening not played")
	check(S.get("flag_father_spar_done", false), "Father spar not played")
	check(S.get("flag_shitou_03_done", false), "Shitou third fight not reached")
	check(game.events_done.has("chaifang"), "Shed event not reached")
	if choice_mode == "first":
		check(game.parry_total > 0, "Never parried")
		check(log_battles.size() >= 4, "Too few battles: %d" % log_battles.size())
	print("prologue slice test: ", "OK" if failures == 0 else "FAILED %d" % failures)
	quit(1 if failures > 0 else 0)
