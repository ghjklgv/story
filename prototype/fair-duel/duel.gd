extends Node3D
signal battle_finished(result: String)

const Arena = preload("res://arena.gd")
const MAX_HP := 60
const MAX_ROUNDS := 12
const STAGGER_LIMIT := 5
const GOLD := Color("#ead19b")
const CREAM := Color("#f4ecda")
const MUTED := Color("#d0c5ad")
const ACTIONS := ["推一把","擋一下","拉衣袖"]
const HINTS := ["推開時氣勢 +1","減傷反推，累積動搖","耗 2 氣勢，拉個踉蹌"]
var arena := Arena.new()
var hud := Control.new()
var hp := MAX_HP
var enemy_hp := MAX_HP
var momentum := 0
var turn := 1
var broken := false
var stagger := 0
var balance_bar: ProgressBar
var foot_tags: Array[Control] = []
var home_positions: Array[Vector3] = []
var cue: Control
var impact: Label
var busy := false
var result := ""
var ally_value: Label
var enemy_value: Label
var ally_bar: ProgressBar
var enemy_bar: ProgressBar
var turn_label: Label
var intent_label: Label
var coach_label: Label
var tempo_label: Label
var result_label: Label
var buttons: Array[Button] = []
var again: Button

func panel_style(fill: Color, edge: Color) -> StyleBoxFlat:
	var st := StyleBoxFlat.new()
	st.bg_color = fill
	st.border_color = edge
	st.set_border_width_all(1)
	st.set_corner_radius_all(4)
	return st

func panel(x: int,y: int,w: int,h: int) -> Panel:
	var p := Panel.new()
	p.position = Vector2(x,y)
	p.size = Vector2(w,h)
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.add_theme_stylebox_override("panel",panel_style(Color("#171e20d9"),Color("#a99b788c")))
	hud.add_child(p)
	return p

func label(parent: Control,x: int,y: int,value: String,font_size: int,color: Color) -> Label:
	var l := Label.new()
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.text = value
	l.position = Vector2(x,y)
	l.add_theme_font_size_override("font_size",font_size)
	l.add_theme_color_override("font_color",color)
	parent.add_child(l)
	return l

func make_button(parent: Control,at: Vector2,extent: Vector2,value: String) -> Button:
	var b := Button.new()
	b.text = value
	b.position = at
	b.size = extent
	b.add_theme_font_size_override("font_size",18)
	b.add_theme_stylebox_override("normal",panel_style(Color("#373a31"),Color("#867657")))
	b.add_theme_stylebox_override("hover",panel_style(Color("#525942"),GOLD))
	b.add_theme_stylebox_override("pressed",panel_style(Color("#5f573d"),GOLD))
	b.add_theme_stylebox_override("disabled",panel_style(Color("#252d29"),Color("#52534a")))
	b.add_theme_color_override("font_color",CREAM)
	parent.add_child(b)
	return b

func _ready() -> void:
	var world_frame := SubViewportContainer.new()
	world_frame.size = Vector2(1280,720)
	world_frame.stretch = true
	world_frame.stretch_shrink = 1
	world_frame.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	world_frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(world_frame)
	var world_view := SubViewport.new()
	world_view.transparent_bg = false
	world_view.own_world_3d = true
	world_view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	world_frame.add_child(world_view)
	world_view.add_child(arena)
	var layer := CanvasLayer.new()
	add_child(layer)
	layer.add_child(hud)
	hud.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	hud.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var theme_ui := Theme.new()
	theme_ui.default_font = preload("res://assets/duel-serif.ttf")
	hud.theme = theme_ui
	for fighter in [arena.player,arena.opponent]:
		var tag := panel(0,0,132,29)
		foot_tags.append(tag)
		home_positions.append(fighter.position)
		var enemy: bool = fighter==arena.opponent
		label(tag,5,7,"石頭" if enemy else "鄭家孩子",14,CREAM)
		var vitality := label(tag,77,7,"",14,CREAM)
		var bar := ProgressBar.new()
		bar.show_percentage = false
		bar.max_value = MAX_HP
		bar.add_theme_stylebox_override("background",panel_style(Color("#302f29"),Color("#302f29")))
		var color := Color("#c47760") if enemy else Color("#83b49c")
		bar.add_theme_stylebox_override("fill",panel_style(color,color))
		tag.add_child(bar)
		bar.position = Vector2(2,1)
		bar.size = Vector2(128,5)
		if enemy:
			enemy_value = vitality
			enemy_bar = bar
			balance_bar = bar.duplicate()
			tag.add_child(balance_bar)
			balance_bar.position.y = 6
			balance_bar.max_value = STAGGER_LIMIT
			balance_bar.add_theme_stylebox_override("fill",panel_style(GOLD,GOLD))
		else:
			ally_value = vitality
			ally_bar = bar
	cue = panel(0,0,165,31)
	intent_label = label(cue,0,1,"",18,GOLD)
	intent_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	intent_label.size.x = 165
	impact = label(hud,0,0,"",24,CREAM)
	impact.add_theme_constant_override("outline_size",5)
	impact.hide()
	var title := panel(22,22,243,61)
	label(title,12,2,"槐里  ·  老槐樹下",19,GOLD)
	turn_label = label(title,12,31,"",15,CREAM)
	var summary := panel(24,596,376,100)
	tempo_label = label(summary,12,8,"",18,GOLD)
	coach_label = label(summary,12,40,"",16,CREAM)
	coach_label.size.x = 352
	coach_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var commands := panel(414,596,842,100)
	for i in range(ACTIONS.size()):
		var button := make_button(commands,Vector2(6+i*278,8),Vector2(272,84),"")
		label(button,12,12,str(i+1),15,GOLD)
		label(button,44,8,ACTIONS[i],20,CREAM)
		label(button,44,44,HINTS[i],14,MUTED)
		button.pressed.connect(play.bind(i))
		buttons.append(button)
	result_label = label(hud,420,505,"",24,CREAM)
	result_label.add_theme_constant_override("outline_size",6)
	result_label.add_theme_color_override("font_outline_color",Color("#222920"))
	again = make_button(hud,Vector2(548,545),Vector2(184,45),"再玩一次  ↵")
	again.pressed.connect(reset)
	reset()

func enemy_intent() -> String:
	if broken: return "破綻"
	return ["低頭要撲","推一把","拉扯"][(turn-1)%3]

func refresh() -> void:
	ally_bar.value = hp
	enemy_bar.value = enemy_hp
	ally_value.text = "%d/%d" % [hp,MAX_HP]
	enemy_value.text = "%d/%d" % [enemy_hp,MAX_HP]
	turn_label.text = "第 %02d 手%s" % [turn, "  ·  乘勢" if broken else ""]
	balance_bar.value = stagger
	intent_label.text = "破綻  ·  沒站穩" if broken else "意圖  ·  "+enemy_intent()
	tempo_label.text = "氣勢   %s%s   %d / 3" % ["◆".repeat(momentum),"◇".repeat(3-momentum),momentum]
	for i in range(buttons.size()):
		buttons[i].disabled = not can_play(i)
		buttons[i].modulate = Color("#abab9f") if buttons[i].disabled else Color.WHITE
	if not busy:
		arena.opponent.rotation.x = .035 if enemy_intent()=="低頭要撲" and result=="" else 0.0
	again.visible = result!=""
	if result!="":intent_label.text = "兩人鬆了手"

func reset() -> void:
	if busy:return
	hp=MAX_HP
	enemy_hp=MAX_HP
	momentum=0
	turn=1
	broken=false
	stagger=0
	result=""
	result_label.text=""
	coach_label.text="石頭：「你還笑！那天我連鞋裡都是泥！」"
	refresh()

func _unhandled_key_input(e: InputEvent) -> void:
	if e is InputEventKey and e.pressed and not e.echo:
		if e.keycode>=KEY_1 and e.keycode<=KEY_3:
			play(e.keycode-KEY_1)
			get_viewport().set_input_as_handled()
		elif e.keycode==KEY_ENTER and result!="":reset()

func can_play(action: int) -> bool:
	if busy or result!="" or action<0 or action>=ACTIONS.size():
		return false
	if action==1:
		return not broken
	return action!=2 or momentum>=2

func play(action: int) -> void:
	if not can_play(action):
		return
	var intent := enemy_intent()
	var follow_up := broken
	var incoming := int({"低頭要撲":16,"推一把":10,"拉扯":8}.get(intent,0))
	busy=true
	refresh()
	if action==1:
		var heavy := intent=="低頭要撲"
		await strike(arena.opponent,arena.player,"擋住")
		hp=maxi(0,hp-roundi(incoming*(.3 if heavy else .5)))
		if hp>0:
			momentum=mini(3,momentum+1)
			stagger=mini(STAGGER_LIMIT,stagger+(3 if heavy else 2))
			refresh()
			await strike(arena.player,arena.opponent,"反推")
			enemy_hp=maxi(0,enemy_hp-1)
			broken=stagger==STAGGER_LIMIT
			coach_label.text="石頭腳下一滑！趁現在推一把，或拉住衣袖。" if broken else "你擋了一下，順手把石頭推了回去。"
	else:
		var damage := 7 if action==0 else 16
		if follow_up:
			damage=roundi(damage*1.3)
		momentum=mini(3,momentum+1) if action==0 else momentum-2
		await strike(arena.player,arena.opponent,ACTIONS[action])
		enemy_hp=maxi(0,enemy_hp-damage)
		coach_label.text="%s，石頭體力 −%d。" % [ACTIONS[action],damage]
		if follow_up:
			broken=false
			stagger=0
		elif enemy_hp>0:
			refresh()
			await strike(arena.opponent,arena.player,intent)
			hp=maxi(0,hp-incoming)
			coach_label.text+=" 石頭還手，你的體力 −%d。" % incoming
	if enemy_hp==0:result="win"
	elif hp==0:result="lose"
	elif not broken:
		if turn>=MAX_ROUNDS:result="draw"
		else:turn+=1
	busy=false
	if result!="":
		result_label.text={"win":"石頭跌坐在草裡，拍拍衣服爬了起來。","lose":"你坐了一屁股泥。石頭伸手拉你起來。","draw":"兩人都累了，躺在樹下分棗子。"}[result]
	refresh()
	if result!="":battle_finished.emit(result)

func _process(_delta: float) -> void:
	if foot_tags.size()!=2: return
	for i in range(2):
		foot_tags[i].position = arena.screen_point(home_positions[i])+Vector2(-66,10)
	cue.visible = not busy
	cue.position = arena.screen_point(arena.opponent.position+Vector3.UP*1.42)+Vector2(-82,-36)

func motion(actor: Node3D, clip: String, duration: float) -> void:
	var animator: AnimationPlayer = actor.get_meta("animator")
	animator.play(clip,.035,animator.get_animation(clip).length/duration)
	animator.advance(0)

func strike(who: Node3D,target: Node3D,caption: String) -> void:
	var home := who.position
	var target_home := target.position
	var direction := home.direction_to(target_home)
	var guarded := caption=="擋住"
	var tug := caption=="拉衣袖" or caption=="拉扯"
	var gap := .55 if guarded or tug else .52
	var approach := target_home-direction*gap
	motion(who,"Step",.39)
	var walk := create_tween()
	walk.tween_property(who,"position",approach,.39).set_trans(Tween.TRANS_SINE)
	await walk.finished
	# Plant the feet before either arm reaches out.
	motion(who,"Tug" if tug else "Push",.68)
	if guarded or tug: motion(target,"Guard",.66)
	await get_tree().create_timer(.23).timeout
	impact.text = caption
	impact.position = arena.screen_point(target_home+Vector3.UP*1.48)+Vector2(-18,-20)
	impact.show()
	if not guarded and not tug: motion(target,"Recoil",.43)
	var reaction := create_tween()
	if tug:
		reaction.tween_interval(.10)
		reaction.tween_property(target,"position",target_home-direction*.055,.16)
	elif not guarded:
		reaction.tween_property(target,"position",target_home+direction*.10,.14)
	reaction.tween_interval(.18)
	reaction.tween_property(target,"position",target_home,.12)
	await reaction.finished
	impact.hide()
	motion(who,"Step",.38)
	var retreat := create_tween()
	retreat.tween_property(who,"position",home,.38).set_trans(Tween.TRANS_SINE)
	await retreat.finished
	motion(who,"Ready",.5)
	motion(target,"Ready",.5)
