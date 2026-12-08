extends Control
## 獨立戰鬥畫面；game 是共用的戰鬥資料擁有者，進出不複製存檔。
const Actor = preload("res://combat_actor.gd")
enum State { ENTER, IDLE, ATTACK, DEFEND, DAMAGE, CAST, DEAD, EXIT }
var state := State.ENTER
var history: Array[int] = [State.ENTER]
var game: Node
var animations_enabled := true
var hero: Node2D
var enemy: Node2D
var stage := Node2D.new()
var controls: HBoxContainer
var intent: Label
var narration: Label
var hero_status: Label
var enemy_status: Label
var hero_bar: ProgressBar
var enemy_bar: ProgressBar
var turn_text: Label
var impact: Label
var stroke := Line2D.new()
var camera_tween: Tween
var volume_button: Button
var pseudo3d_enabled := true
const HERO_HOME := Vector2(340, 588)
const ENEMY_HOME := Vector2(935, 588)

func set_state(next: State) -> void:
	state = next
	history.append(next)

func _ready() -> void:
	theme = game.theme
	mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(stage)
	var backdrop := Sprite2D.new()
	backdrop.centered = false
	backdrop.texture = load("res://art/street-v1/inn-courtyard.png")
	backdrop.scale = Vector2(1280.0 / backdrop.texture.get_width(), 800.0 / backdrop.texture.get_height())
	stage.add_child(backdrop)
	var tint := ColorRect.new()
	tint.size = Vector2(1280, 800)
	tint.color = Color(0.025, 0.055, 0.05, 0.38)
	tint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stage.add_child(tint)
	for id in ["player", "blade"]:
		var actor := Actor.new()
		stage.add_child(actor)
		actor.configure(id)
		actor.position = HERO_HOME if id == "player" else ENEMY_HOME
		if id == "player": hero = actor
		else: enemy = actor
	stroke.width = 7
	stroke.default_color = Color(0.97, 0.91, 0.75, 0.88)
	stroke.antialiased = true
	stroke.begin_cap_mode = Line2D.LINE_CAP_ROUND
	stroke.end_cap_mode = Line2D.LINE_CAP_ROUND
	stroke.width_curve = Curve.new()
	stroke.width_curve.add_point(Vector2(0, 0.05))
	stroke.width_curve.add_point(Vector2(0.5, 1))
	stroke.width_curve.add_point(Vector2(1, 0.05))
	stroke.hide()
	stage.add_child(stroke)
	var top: PanelContainer = game.panel(self, Vector2(30, 24), Vector2(1220, 115))
	var top_content := Control.new()
	top.add_child(top_content)
	game.make_label(top_content, "槐下驛  ／  切磋", Vector2(0, 0), Vector2(300, 25), 18, game.GOLD)
	hero_status = game.make_label(top_content, "", Vector2(0, 31), Vector2(440, 28), 21)
	enemy_status = game.make_label(top_content, "", Vector2(765, 31), Vector2(420, 28), 21)
	hero_bar = health_bar(top_content, Vector2(0, 66), 100, Color("8caf98"))
	enemy_bar = health_bar(top_content, Vector2(765, 66), 70, Color("c88870"))
	turn_text = game.make_label(top_content, "", Vector2(470, 14), Vector2(260, 48), 22, game.GOLD)
	turn_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	volume_button = game.make_button(self, "立體演出：開  ·  點此比較", toggle_volume, 265)
	volume_button.position = Vector2(508, 152)
	impact = game.make_label(self, "", Vector2(440, 240), Vector2(400, 80), 36, game.PAPER)
	impact.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	impact.add_theme_color_override("font_outline_color", Color("18251f"))
	impact.add_theme_constant_override("outline_size", 8)
	var lower: PanelContainer = game.panel(self, Vector2(30, 615), Vector2(1220, 165))
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 10)
	lower.add_child(column)
	intent = Label.new()
	intent.add_theme_font_size_override("font_size", 22)
	intent.add_theme_color_override("font_color", game.JADE)
	column.add_child(intent)
	narration = Label.new()
	narration.custom_minimum_size = Vector2(1170, 37)
	narration.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	column.add_child(narration)
	controls = HBoxContainer.new()
	controls.add_theme_constant_override("separation", 12)
	column.add_child(controls)
	set_state(State.IDLE)
	sync()
	set_volume_enabled(true)

func toggle_volume() -> void:
	set_volume_enabled(not pseudo3d_enabled)

func set_volume_enabled(value: bool) -> void:
	pseudo3d_enabled = value
	volume_button.text = "立體演出：%s  ·  點此比較" % ("開" if value else "關")
	for actor in [hero, enemy]:
		actor.pseudo3d = value
		actor.update_volume()
		actor.queue_redraw()

func _process(_delta: float) -> void:
	if not pseudo3d_enabled: return
	# A small lighting shift follows the view; there is no unrestricted card spin.
	var pointer := clampf((get_local_mouse_position().x - 640) / 640.0, -1.0, 1.0)
	hero.light_sweep = pointer * 0.45
	enemy.light_sweep = -pointer * 0.45

func health_bar(parent: Node, at: Vector2, maximum: int, color: Color) -> ProgressBar:
	var bar := ProgressBar.new()
	bar.show_percentage = false
	bar.position = at
	bar.size = Vector2(415, 9)
	bar.max_value = maximum
	bar.add_theme_stylebox_override("fill", game.box(color, color, 3, 0))
	parent.add_child(bar)
	return bar

func sync() -> void:
	hero_status.text = "%s    %d / 100" % [game.player_name, game.battle_hp]
	enemy_status.text = "渡口刀客    %d / 70" % game.enemy_hp
	hero_bar.value = game.battle_hp
	enemy_bar.value = game.enemy_hp
	turn_text.text = "第 %d 合  ·  氣勢 %d" % [game.turn + 1, game.momentum]
	intent.text = "破綻已現 · 乘勢追擊" if game.opening else "觀其起手：" + ["蓄力重劈 → 架招", "架招反擊 → 佯攻", "搶步直刺 → 迎擊"][game.turn % 3]
	narration.text = game.battle_log
	for child in controls.get_children():
		controls.remove_child(child)
		child.queue_free()
	if game.opening:
		game.make_button(controls, "乘勢追擊", func(): request("follow"), 230)
	else:
		for entry in [["迎擊", "attack"], ["架招", "guard"], ["佯攻", "feint"]]:
			var action: String = entry[1]
			game.make_button(controls, entry[0], func(): request(action), 185)
	var heal: Button = game.make_button(controls, "用藥 %d" % game.data.herbs, func(): request("heal"), 185)
	heal.disabled = game.data.herbs <= 0 or game.battle_hp >= 100 or game.opening
	game.make_button(controls, "認輸 · 收招", func(): request("surrender"), 185)
	if state != State.IDLE:
		for button in controls.get_children(): button.disabled = true

func accepts(action: String) -> bool:
	if state != State.IDLE or game.mode != "battle": return false
	if action == "surrender": return true
	if game.opening: return action == "follow"
	if action == "heal": return game.data.herbs > 0 and game.battle_hp < 100
	return action in ["attack", "guard", "feint"]

func request(action: String) -> void:
	if not accepts(action): return
	if not animations_enabled:
		if action == "surrender": game.finish_battle(false)
		else: game.resolve_battle_action(action)
		return
	for button in controls.get_children(): button.disabled = true
	if action == "surrender":
		set_state(State.EXIT)
		game.finish_battle(false)
		return
	var correct: bool = action == ["guard", "feint", "attack"][game.turn % 3]
	var counter: bool = correct or action == "follow"
	set_state(State.CAST if action == "heal" else (State.DEFEND if action == "guard" else State.ATTACK))
	intent.text = "回氣中……" if action == "heal" else "交鋒中……"
	hero.set_pose("cast" if action == "heal" else ("defend" if action == "guard" else "attack"))
	enemy.set_pose("defend" if action == "feint" and correct else "attack")
	var advance := create_tween().set_parallel(true)
	advance.tween_property(hero, "lean", 0.7 if action != "heal" else 0.0, 0.24)
	advance.tween_property(enemy, "lean", 0.55, 0.24)
	advance.tween_property(hero, "grounding", 0.7, 0.24)
	advance.tween_property(enemy, "grounding", 0.7, 0.24)
	advance.tween_property(hero, "position:x", 535.0 if action != "heal" else HERO_HOME.x, 0.24).set_trans(Tween.TRANS_QUAD)
	advance.tween_property(enemy, "position:x", 760.0, 0.24).set_trans(Tween.TRANS_QUAD)
	await advance.finished
	set_state(State.DAMAGE)
	if action == "heal":
		hero.modulate = Color("a1ebc0")
		impact.text = "回氣"
	elif counter:
		enemy.set_pose("damage")
		enemy.modulate = Color("f5b9a6")
		impact.text = "乘勢追擊" if action == "follow" else "拆招 · 破綻"
	else:
		hero.set_pose("damage")
		hero.modulate = Color("f5b9a6")
		impact.text = "失守"
	var arc := PackedVector2Array()
	for i in range(25):
		var t := float(i) / 24
		arc.append(Vector2(530, 440).bezier_interpolate(Vector2(595, 305), Vector2(730, 310), Vector2(790, 405), t))
	stroke.points = arc
	stroke.visible = action != "heal"
	var hit := create_tween()
	hit.tween_property(stage, "position:x", 5.0, 0.04)
	hit.tween_property(stage, "position:x", -5.0, 0.04)
	hit.tween_property(stage, "position:x", 0.0, 0.04)
	hit.tween_interval(0.15)
	await hit.finished
	stroke.hide()
	hero.modulate = Color.WHITE
	enemy.modulate = Color.WHITE
	# Resolve once, after the hit. Repeated clicks are ignored for the entire action.
	game.resolve_battle_action(action)
	if game.mode != "battle": return
	if state == State.DEAD: return
	var retreat := create_tween().set_parallel(true)
	retreat.tween_property(hero, "lean", 0.0, 0.22)
	retreat.tween_property(enemy, "lean", 0.0, 0.22)
	retreat.tween_property(hero, "grounding", 1.0, 0.22)
	retreat.tween_property(enemy, "grounding", 1.0, 0.22)
	retreat.tween_property(hero, "position", HERO_HOME, 0.22)
	retreat.tween_property(enemy, "position", ENEMY_HOME, 0.22)
	await retreat.finished
	hero.set_pose("idle")
	enemy.set_pose("idle")
	impact.text = ""
	set_state(State.IDLE)
	sync()

func show_result(won: bool) -> void:
	set_state(State.DEAD)
	hero.set_pose("idle" if won else "dead")
	enemy.set_pose("dead" if won else "idle")
	impact.text = "承讓" if won else "勝敗乃兵家常事"
	for child in controls.get_children():
		controls.remove_child(child)
		child.queue_free()
	hero_bar.value = game.battle_hp
	enemy_bar.value = game.enemy_hp
	hero_status.text = "%s    %d / 100" % [game.player_name, game.battle_hp]
	enemy_status.text = "渡口刀客    %d / 70" % game.enemy_hp
	intent.text = "切磋結束 · 得勝" if won else "切磋結束 · 點到為止"
	narration.text = "交情與耗時將在收招後結算，回到原來的庭院位置。"
	game.make_button(controls, "收招 · 回到庭院", func():
		if state != State.DEAD: return
		set_state(State.EXIT)
		game.finish_battle(won), 280)
