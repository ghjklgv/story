extends Node3D

var rng := RandomNumberGenerator.new()
var materials := {}


func paint(color: String) -> StandardMaterial3D:
	if not materials.has(color):
		var m := StandardMaterial3D.new()
		m.albedo_color = Color(color)
		m.roughness = .94
		materials[color] = m
	return materials[color]

func piece(parent: Node3D, mesh: Mesh, at: Vector3, color: String) -> MeshInstance3D:
	var part := MeshInstance3D.new()
	part.mesh = mesh
	part.material_override = paint(color)
	parent.add_child(part)
	part.position = at
	return part

func block(parent: Node3D, at: Vector3, size: Vector3, color: String) -> MeshInstance3D:
	var box := BoxMesh.new()
	box.size = size
	return piece(parent,box,at,color)

func tapered(parent: Node3D, a: Vector3, b: Vector3, lower: float, upper: float, color: String) -> MeshInstance3D:
	var mesh := CylinderMesh.new()
	mesh.radial_segments = 9
	mesh.rings = 1
	mesh.height = a.distance_to(b)
	mesh.bottom_radius = lower
	mesh.top_radius = upper
	var part := piece(parent,mesh,(a+b)*.5,color)
	part.quaternion = Quaternion(Vector3.UP,(b-a).normalized())
	return part

func stall(at: Vector3, angle: float, dye: String) -> void:
	var frame := Node3D.new()
	add_child(frame)
	frame.position = at
	frame.rotation.y = angle
	for x: float in [-1.1,1.1]:
		for z: float in [-.58,.58]:
			block(frame,Vector3(x,1.02,z),Vector3(.075,2.04,.075),"62503c")
	block(frame,Vector3(0,.71,0),Vector3(2.35,.17,1.15),"846849")
	# 布面分跨垂墜，前後兩道棚桿承重。
	for i in range(12):
		var x := (i-5.5)*.205
		var sag := .13*(1.0-pow(absf(x)/1.22,2))
		var canvas := block(frame,Vector3(x,2.13-sag,0),Vector3(.217,.033,1.68),dye)
		canvas.rotation = Vector3(.19,0,.17*x)
		block(frame,Vector3(x,1.91-sag,.815),Vector3(.209,.16,.026),dye)
	for x: float in [-.72,0,.72]:
		block(frame,Vector3(x,.39,.44),Vector3(.64,.57,.1),"594438")
	var board := ShaderMaterial.new()
	board.shader = preload("res://platform.gdshader")
	board.set_shader_parameter("timber",preload("res://assets/deck-grain.png"))
	for part in frame.get_children():
		if part is MeshInstance3D and part.position.y < 1.2:
			part.material_override = board
	for k in range(2):
		var tray := Node3D.new()
		frame.add_child(tray)
		tray.position = Vector3(-.66+k*.76,.82,.19 if k==0 else -.18)
		tapered(tray,Vector3.ZERO,Vector3.UP*.10,.22,.32,"71553a")
		for j in range(11):
			var angle_f := j*2.40
			var radius := .064*sqrt(float(j))
			var fruit := SphereMesh.new()
			fruit.radial_segments = 8
			fruit.rings = 3
			fruit.radius = .075
			fruit.height = .13
			piece(tray,fruit,Vector3(cos(angle_f)*radius,.15-radius*.18,sin(angle_f)*radius),"ab7050" if k==0 else "9d9963")
	lantern(frame,Vector3(-.96,1.58,.65),.78)
	lantern(frame,Vector3(.96,1.58,.65),.78)

func lantern(parent: Node3D, at: Vector3, size: float) -> void:
	var fixture := Node3D.new()
	parent.add_child(fixture)
	fixture.position = at
	fixture.scale *= size
	var globe := SphereMesh.new()
	globe.radial_segments = 12
	globe.rings = 7
	globe.radius = .205
	globe.height = .46
	piece(fixture,globe,Vector3.ZERO,"ed9d58")
	var glow := paint("ed9d58")
	glow.emission_enabled = true
	glow.emission = Color("ffab57")
	glow.emission_energy_multiplier = 1.1
	for y: float in [-.212,.212]:
		tapered(fixture,Vector3.UP*(y-.022),Vector3.UP*(y+.022),.108,.108,"51352c")
	for j in range(5):
		var y := float(j-2)*.066
		var radius := .205*sqrt(1.0-pow(y/.23,2))
		tapered(fixture,Vector3.UP*y,Vector3.UP*(y+.009),radius,radius,"af5f32")
	block(fixture,Vector3(0,-.30,0),Vector3(.03,.14,.03),"ad4c30")
	var light := OmniLight3D.new()
	light.light_color = Color("ffaf69")
	light.light_energy = 1.8
	light.omni_range = 3.4
	fixture.add_child(light)

func tree(at: Vector3, size: float) -> void:
	var trunk := Node3D.new()
	add_child(trunk)
	trunk.position = at
	trunk.scale *= size
	var joint := Vector3(-.2,1.95,.15)
	tapered(trunk,Vector3.ZERO,joint,.43,.27,"534a36")
	var leaves: Array[Transform3D] = []
	var shades: Array[Color] = []
	for i in range(10):
		var angle := i*2.40
		var reach := rng.randf_range(1.15,2.35)
		var end := Vector3(cos(angle)*reach,rng.randf_range(3.1,4.5),sin(angle)*reach)
		var elbow := joint.lerp(end,.57)-Vector3.UP*.42
		tapered(trunk,joint,elbow,.19,.115,"584c36")
		tapered(trunk,elbow,end,.12,.045,"68573c")
		for n in range(490):
			var offset := Vector3(rng.randf_range(-1,1),rng.randf_range(-1,1),rng.randf_range(-1,1))
			if offset.length_squared()>1: continue
			var center := end+offset*Vector3(1.24,.64,1.06)
			var basis := Basis(Vector3.UP,rng.randf_range(-PI,PI)).scaled(Vector3(.255,.115,.208)*rng.randf_range(.65,1.35))
			leaves.append(Transform3D(basis,center))
			shades.append(Color("4e593d").lerp(Color("9caa64"),clampf(.42+offset.y*.36+rng.randf_range(-.19,.19),0,1)))
	var mesh := SphereMesh.new()
	mesh.radial_segments = 5
	mesh.rings = 2
	var leaf_material := StandardMaterial3D.new()
	leaf_material.vertex_color_use_as_albedo = true
	mesh.material = leaf_material
	var batch := MultiMesh.new()
	batch.transform_format = MultiMesh.TRANSFORM_3D
	batch.use_colors = true
	batch.mesh = mesh
	batch.instance_count = leaves.size()
	for i in range(leaves.size()):
		batch.set_instance_transform(i,leaves[i])
		batch.set_instance_color(i,shades[i])
	var crown := MultiMeshInstance3D.new()
	crown.multimesh = batch
	trunk.add_child(crown)
	var sway := create_tween().set_loops().set_trans(Tween.TRANS_SINE)
	var period := rng.randf_range(2.0,3.1)
	sway.tween_property(crown,"rotation:z",.012,period)
	sway.tween_property(crown,"rotation:z",-.012,period)

func _ready() -> void:
	rng.seed = 201
	var ground := PlaneMesh.new()
	ground.size = Vector2(64,64)
	var floor_node := piece(self,ground,Vector3(0,-.025,0),"c8c2ab")
	var stone := ShaderMaterial.new()
	stone.shader = preload("res://square-ground.gdshader")
	stone.set_shader_parameter("paving",preload("res://assets/flagstone-tile.png"))
	stone.set_shader_parameter("soil",preload("res://assets/earth-tile.png"))
	floor_node.material_override = stone
	tree(Vector3(-5.9,0,-5.2),1.08)
	tree(Vector3(8,0,-8.5),1.24)
	tree(Vector3(-1,0,-16),1.36)
	stall(Vector3(4.6,0,-3.8),-.35,"696052")
	stall(Vector3(-5.26,0,-4.5),.68,"575f61")
	for x: float in [-2.35,.1]:
		lantern(self,Vector3(x,1.98,-6.36),.94)
	# 老槐枝從左側探入鏡頭，拉開近處葉影與遠處屋脊。
	tree(Vector3(-5.25,0,2.9),.81)
	for x: float in [-5.1,-3.25,-1.4,.45,2.3,4.15]:
		var wall := block(self,Vector3(x,.79,-9.7),Vector3(1.86,1.58,.26),"a49781")
		var plaster := paint("a49781")
		plaster.albedo_texture = preload("res://assets/earth-god-shrine_plaster.png")
		block(self,wall.position+Vector3.UP*.83,Vector3(1.94,.13,.41),"424b4d")
		block(self,wall.position+Vector3(.9,0,.07),Vector3(.14,1.65,.32),"655a4d")
	for flank: float in [-1,1]:
		for i in range(13):
			var at := Vector3(flank*(3.4+.26*i),0,-6.5+.18*sin(i))
			var shrub := SphereMesh.new()
			shrub.radial_segments = 8
			shrub.rings = 4
			shrub.radius = .32
			shrub.height = .45
			piece(self,shrub,at+Vector3.UP*.16,"405748" if i%3 else "506349")
	var plaque := block(self,Vector3(-1.22,2.48,-6.68),Vector3(1.12,.35,.07),"392d26")
	var inscription := Label3D.new()
	inscription.font = preload("res://assets/duel-serif.ttf")
	inscription.text = "土 地 廟"
	inscription.font_size = 50
	inscription.pixel_size = .004
	inscription.modulate = Color("eac994")
	inscription.outline_size = 0
	plaque.add_child(inscription)
	inscription.position.z = .041
	var altar := Vector3(-1.17,.67,-6.65)
	block(self,altar,Vector3(1.1,.09,.38),"613b2d")
	for dx: float in [-.45,.45]:
		block(self,altar+Vector3(dx,-.23,0),Vector3(.08,.46,.25),"4e342a")
	var bowl := altar+Vector3.UP*.05
	tapered(self,bowl,bowl+Vector3.UP*.15,.12,.195,"685343")
	for i in range(3):
		var base := bowl+Vector3((i-1)*.046,.13,0)
		tapered(self,base,base+Vector3((i-1)*.045,.27,.013),.009,.007,"9a5736")
