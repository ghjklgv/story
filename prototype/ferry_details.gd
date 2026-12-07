extends RefCounted
const Art = preload("res://ferry_art.gd")

static func cylinder(s,at: Vector3,radius: float,height: float,surface: Material,parent: Node = null) -> MeshInstance3D:
	var mesh := CylinderMesh.new()
	mesh.top_radius = radius*0.92
	mesh.bottom_radius = radius
	mesh.height = height
	mesh.radial_segments = 16
	return s.mesh_node(mesh,at,surface,parent)

static func beam(s,a: Vector3,b: Vector3,width: float,surface: Material,parent: Node = null) -> void:
	var node: MeshInstance3D = s.box((a+b)*0.5,Vector3(width,width,a.distance_to(b)),surface,parent)
	node.quaternion = Quaternion(Vector3.FORWARD,(b-a).normalized())

static func barrel(s,at: Vector3,parent: Node = null) -> void:
	cylinder(s,at+Vector3(0,0.47,0),0.39,0.94,s.wood,parent)
	var iron: Material = s.material("35434b",0.45)
	for y in [0.14,0.77]:
		var hoop := TorusMesh.new()
		hoop.inner_radius = 0.37
		hoop.outer_radius = 0.42
		hoop.rings = 20
		hoop.ring_segments = 6
		var ring: MeshInstance3D = s.mesh_node(hoop,at+Vector3(0,y,0),iron,parent)
		ring.scale.y = 0.28

static func rope_coil(s,at: Vector3,parent: Node = null) -> void:
	for i in range(3):
		var hoop := TorusMesh.new()
		hoop.inner_radius = 0.19+i*0.065
		hoop.outer_radius = 0.23+i*0.065
		hoop.rings = 24
		hoop.ring_segments = 6
		var coil: MeshInstance3D = s.mesh_node(hoop,at+Vector3(0,0.045,0),s.material("a49773"),parent)
		coil.scale.y = 0.45

static func decorate(s) -> void:
	var house: Node3D = s.house_root
	var stone: Material = Art.surface(0,Color("8b99a1"),0.55)
	# Foundation, inset wall beams, rafters and shop awning make a dense focal group.
	s.box(Vector3(0,-0.21,0.35),Vector3(7.2,0.6,4.9),stone,house)
	for i in range(5):
		s.box(Vector3(0,-0.35+i*0.12,3.0-i*0.29),Vector3(2.45,0.16,0.36),stone,house)
	for x in [-2.75,-0.67,0.67,2.75]: s.box(Vector3(x,1.58,1.37),Vector3(0.10,2.95,0.10),s.dark_wood,house)
	for y in [0.5,2.4,2.96]: s.box(Vector3(0,y,1.38),Vector3(5.65,0.10,0.12),s.dark_wood,house)
	for z in [-1.15,-0.50,0.15,0.80]: s.box(Vector3(-2.82,1.55,z),Vector3(0.1,2.9,0.10),s.dark_wood,house)
	for i in range(17): s.box(Vector3(-3.3+i*0.41,3.05,1.85),Vector3(0.09,0.14,0.9),s.dark_wood,house)
	var canvas: Material = Art.surface(3,Color("a98f71"),0.65)
	var awning := PackedVector3Array([Vector3(-2.7,2.55,1.7),Vector3(-2.7,2.17,2.85),Vector3(2.7,2.55,1.7),Vector3(2.7,2.55,1.7),Vector3(-2.7,2.17,2.85),Vector3(2.7,2.17,2.85)])
	s.mesh_node(s.triangles(awning),Vector3.ZERO,canvas,house)
	for x in [-2.55,2.55]:
		cylinder(s,Vector3(x,1.0,2.65),0.065,2.5,s.dark_wood,house)
		beam(s,Vector3(x,2.5,1.55),Vector3(x,2.17,2.9),0.07,s.wood,house)
	beam(s,Vector3(-2.7,2.17,2.85),Vector3(2.7,2.17,2.85),0.07,s.wood,house)
	for i in range(6):
		var fabric: Material = Art.surface(3,Color("775d4b" if i%2 else "a59679"),0.7)
		s.box(Vector3(-2.25+i*0.9,2.04,2.84),Vector3(0.86,0.27,0.025),fabric,house)
	barrel(s,Vector3(-2.15,0.1,2.05),house)
	barrel(s,Vector3(-3.25,-0.35,1.2),house)
	var clay: Material = s.material("6c6658")
	for i in range(3):
		cylinder(s,Vector3(2.0+i*0.3,0.35,2.0),0.12,0.45,clay,house)
	# Tea setting remains outside the established walkable path.
	var table_at: Vector3 = s.logical_to_world(Vector2(290,375))
	cylinder(s,table_at+Vector3(0,0.43,0),0.11,0.86,s.dark_wood)
	cylinder(s,table_at+Vector3(0,0.88,0),0.64,0.10,s.wood)
	for x in [-0.88,0.88]:
		cylinder(s,table_at+Vector3(x,0.23,0.1),0.23,0.46,s.wood)
	for i in range(3): cylinder(s,table_at+Vector3(sin(i*2.2)*0.28,0.98,cos(i*2.2)*0.28),0.055,0.12,clay)
	var banner_surface: Material = Art.surface(3,Color("825345"),0.8)
	s.box(Vector3(-2.95,1.85,2.0),Vector3(0.50,1.2,0.02),banner_surface,house)
	var banner := Label3D.new()
	banner.text = "茶"
	banner.font = s.game.font
	banner.font_size = 72
	banner.pixel_size = 0.005
	banner.modulate = Color("d1bc8b")
	banner.outline_size = 0
	banner.position = Vector3(-2.95,1.85,2.03)
	house.add_child(banner)
	# Bench, timber bundles, cargo and coiled mooring ropes.
	var cargo: Vector3 = s.logical_to_world(Vector2(580,355))
	barrel(s,cargo+Vector3(-1.1,0,0.6))
	barrel(s,cargo+Vector3(-1.7,0,0.1))
	for i in range(7):
		var sack: MeshInstance3D = s.sphere(cargo+Vector3(1.5+(i%3)*0.32,0.3+int(i/3)*0.35,(i%2)*0.32),0.36,Art.surface(3,Color("a28e6b"),1.0))
		sack.scale = Vector3(1,0.85,0.7)
	for point in [Vector2(1080,645),Vector2(200,695),Vector2(880,705)]:
		var at: Vector3 = s.logical_to_world(point)
		barrel(s,at)
		barrel(s,at+Vector3(0.8,0,0.3))
		rope_coil(s,at+Vector3(-0.5,0,0.4))
	# Low dock bollards and several real rope strands catch the warm lamplight.
	var lamp_at: Vector3 = s.logical_to_world(Vector2(820,405))
	cylinder(s,lamp_at+Vector3(0,1.3,0),0.065,2.6,s.dark_wood)
	beam(s,lamp_at+Vector3(0,2.6,0),lamp_at+Vector3(0.6,2.6,0),0.06,s.dark_wood)
	s.lantern(s.world,lamp_at+Vector3(0.54,2.32,0))
	for x in [-5.7,-3.8,-1.9,0.0,1.9,3.8,5.7]:
		s.box(Vector3(x,0.55,7.2),Vector3(0.24,1.1,0.24),stone)
		s.box(Vector3(x,1.13,7.2),Vector3(0.32,0.08,0.32),stone)
		s.sphere(Vector3(x,1.24,7.2),0.12,stone)
	# Nonblocking riparian vegetation is placed around the perimeter, not on routes.
	for i in range(18):
		var point := Vector2(180+i*59,680+sin(i*2.3)*8)
		var plant := QuadMesh.new()
		plant.size = Vector2(1.2+(i%3)*0.25,1.1)
		var surface: ShaderMaterial = Art.leaves(2 if i%2 else 3)
		s.leaf_cards.append(surface)
		var at: Vector3 = s.logical_to_world(point)+Vector3(0,0.42,0)
		var card: MeshInstance3D = s.mesh_node(plant,at,surface)
		card.rotation.y = -0.4+sin(i*2.1)*0.6
	for i in range(13):
		var point := Vector2(450+i*55,300+i*11)
		var plant := QuadMesh.new()
		plant.size = Vector2(1.1,1.0)
		var surface: ShaderMaterial = Art.leaves(3)
		s.leaf_cards.append(surface)
		s.mesh_node(plant,s.logical_to_world(point)+Vector3(0,0.4,0),surface)

static func make_boat(s) -> void:
	var boat := Node3D.new()
	boat.position = s.logical_to_world(Vector2(1185,275))
	boat.rotation.y = -0.25
	s.world.add_child(boat)
	s.boat = boat
	var zs := [-3.5,-2.65,0.0,2.65,3.4]
	var widths := [0.13,1.40,1.62,1.40,0.20]
	for side in [-1.0,1.0]:
		for row in range(5):
			var vertices := PackedVector3Array()
			for i in range(4):
				var a := float(row)/5
				var b := float(row+1)/5
				var p := Vector3(side*widths[i]*lerpf(0.45,1.0,a),lerpf(-0.5,0.62,a),zs[i])
				var q := Vector3(side*widths[i+1]*lerpf(0.45,1.0,a),lerpf(-0.5,0.62,a),zs[i+1])
				var r := Vector3(side*widths[i]*lerpf(0.45,1.0,b),lerpf(-0.5,0.62,b),zs[i])
				var t := Vector3(side*widths[i+1]*lerpf(0.45,1.0,b),lerpf(-0.5,0.62,b),zs[i+1])
				vertices.append_array(PackedVector3Array([p,q,r,r,q,t]))
			s.mesh_node(s.triangles(vertices),Vector3.ZERO,s.wood,boat)
	for i in range(28):
		var z := -3.3+(i+0.5)*6.6/28
		var width := 3.0*(1.0-pow(absf(z)/3.4,4)*0.75)
		s.box(Vector3(0,0.47,z),Vector3(width,0.10,6.6/28-0.012),s.wood,boat)
	for x in [-1.5,1.5]:
		for z in [-1.9,1.9]: cylinder(s,Vector3(x,1.50,z),0.065,2.0,s.dark_wood,boat)
	var roof := PackedVector3Array()
	for i in range(24):
		var a := PI*i/24
		var b := PI*(i+1)/24
		var p := Vector3(cos(a)*1.85,1.80+sin(a)*1.13,0)
		var q := Vector3(cos(b)*1.85,1.80+sin(b)*1.13,0)
		roof.append_array(PackedVector3Array([p+Vector3(0,0,-2.2),q+Vector3(0,0,-2.2),p+Vector3(0,0,2.2),p+Vector3(0,0,2.2),q+Vector3(0,0,-2.2),q+Vector3(0,0,2.2)]))
	s.mesh_node(s.triangles(roof),Vector3.ZERO,Art.surface(3,Color("a08b63"),0.9),boat)
	for z in [-2.25,-1.1,0.0,1.1,2.25]:
		for i in range(16):
			var a := PI*i/16
			var b := PI*(i+1)/16
			beam(s,Vector3(cos(a)*1.89,1.81+sin(a)*1.15,z),Vector3(cos(b)*1.89,1.81+sin(b)*1.15,z),0.055,s.dark_wood,boat)
	barrel(s,Vector3(-0.7,0.52,2.4),boat)
	rope_coil(s,Vector3(0.5,0.52,2.75),boat)
	beam(s,Vector3(1.55,0.9,2.5),Vector3(2.4,0.15,4.0),0.07,s.wood,boat)
	s.lantern(boat,Vector3(0.85,1.65,2.22))
