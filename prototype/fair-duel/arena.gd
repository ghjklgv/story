extends Node3D
## 廟會與槐樹下的小路共享鏡頭、深度與日照。
@export var spawn_fighters := true
var player: Node3D
var opponent: Node3D
var camera := Camera3D.new()

func prop(path: String, pos: Vector3, angle := 0.0, factor := 1.0) -> Node3D:
	var o: Node3D = load("res://assets/"+path+".glb").instantiate()
	add_child(o)
	o.position = pos
	o.rotation.y = angle
	o.scale *= factor
	return o

func character(id: String, pos: Vector3, height: float) -> Node3D:
	var figure := prop(id,pos,.13,height)
	# 頂點色取自專案角色轉面圖；降低量化表面的直射光，保留五官和衣褶。
	for child in figure.find_children("*","MeshInstance3D"):
		if id.ends_with("-rig"):
			for surface in child.mesh.get_surface_count():
				var paint := child.mesh.surface_get_material(surface).duplicate() as StandardMaterial3D
				paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
				paint.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST_WITH_MIPMAPS
				child.set_surface_override_material(surface,paint)
			continue
		var ink := ShaderMaterial.new()
		var pigment := Shader.new()
		pigment.code = "shader_type spatial; render_mode unshaded; void fragment(){ ALBEDO = pow(max(COLOR.rgb,vec3(.001)),vec3(.53)) * vec3(1.0,.975,.94); }"
		ink.shader = pigment
		child.material_override = ink
	return figure

func _ready() -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("#485d67")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("a9c1d1")
	env.ambient_light_energy = .39
	env.fog_enabled = true
	env.fog_light_color = Color("#526e78")
	env.fog_density = .016
	env.fog_depth_begin = 13.5
	env.fog_depth_end = 48.0
	env.fog_mode = Environment.FOG_MODE_DEPTH
	var world := WorldEnvironment.new()
	world.environment = env
	add_child(world)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-52,-29,-12)
	sun.light_energy = .43
	sun.light_color = Color("e1c5ab")
	sun.shadow_enabled = true
	add_child(sun)
	var square := preload("res://fairground.gd").new()
	add_child(square)
	prop("earth-god-shrine",Vector3(-1.2,0,-7.8),.1,1.25)
	prop("village-house",Vector3(5.7,0,-11),-.32,.84)
	prop("village-house",Vector3(-9,0,-12),.4,.87)
	prop("village-house",Vector3(-3.7,0,-15.0),.16,.94)
	prop("pennant-line",Vector3(-4.6,0,-5.4),.24,.94)
	prop("pennant-line",Vector3(4.8,0,-5.5),-.52,.90)
	prop("bamboo-steamers",Vector3(5.30,.81,-3.4),.2,.65)
	var villagers := [
		["village-kid",Vector3(-2.55,0,-1.35),.92],
		["shi-mother",Vector3(3.64,0,-3.35),1.22],
		["merchant",Vector3(4.51,0,-4.52),1.32]]
	for entry in villagers:
		var spectator := character(entry[0],entry[1],entry[2])
		spectator.rotation.y = -.42 if spectator.position.x>0 else .42
		var idle := create_tween().set_loops().set_trans(Tween.TRANS_SINE)
		var beat := 1.25+.13*absf(spectator.position.x)
		idle.tween_property(spectator,"rotation:z",.022,beat)
		idle.tween_property(spectator,"rotation:z",-.014,beat)
	character("han",Vector3(-3.6,0,-3.85),1.23)
	add_child(camera)
	camera.position = Vector3(0,4.90,10.45)
	camera.look_at(Vector3(0,.45,0))
	camera.fov = 30.0
	camera.current = true
	if not spawn_fighters:
		return
	player = character("zheng-rig",front_slot(470),1.23)
	opponent = character("shitou-rig",front_slot(820),1.30)
	player.rotation.y = 1.38
	opponent.rotation.y = -1.38
	for child in [player,opponent]:
		var animator: AnimationPlayer = child.find_child("AnimationPlayer",true,false)
		animator.play("Ready")
		child.set_meta("animator",animator)

# Canvas 原型在 1280 × 720 畫布上，單人前排的腳底同在 y=455。
func front_slot(x: float) -> Vector3:
	var extent := tan(deg_to_rad(camera.fov*.5))
	var ray := camera.basis * Vector3((x-640.0)/360.0*extent,(360.0-455.0)/360.0*extent,-1)
	return camera.position - ray*(camera.position.y/ray.y)

func screen_point(point: Vector3) -> Vector2:
	return camera.unproject_position(point)*Vector2(1280,720)/get_viewport().get_visible_rect().size
