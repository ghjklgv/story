extends Node3D

const SPEED := 5.0
const FOLLOW_OFFSET := Vector3(0, 16.78, 20)
@onready var player: CharacterBody3D = $Player
@onready var camera: Camera3D = $Camera
var overview := false
var last_stop := ""
var nearest: Marker3D

func _ready() -> void:
	update_view()
	update_stop()

func _physics_process(delta: float) -> void:
	var direction := Input.get_vector("ui_left", "ui_right", "ui_up", "ui_down")
	direction += Vector2(int(Input.is_physical_key_pressed(KEY_D)) - int(Input.is_physical_key_pressed(KEY_A)),
		int(Input.is_physical_key_pressed(KEY_S)) - int(Input.is_physical_key_pressed(KEY_W)))
	walk(direction.limit_length(), delta)
	update_view()
	update_stop()

func walk(direction: Vector2, delta: float) -> void:
	player.velocity.x = direction.x * SPEED
	player.velocity.z = direction.y * SPEED
	player.velocity.y -= 18.0 * delta
	player.move_and_slide()

func update_view() -> void:
	if overview:
		camera.projection = Camera3D.PROJECTION_ORTHOGONAL
		camera.size = maxf(70, 106 / camera.get_viewport().get_visible_rect().size.aspect())
		camera.position = Vector3(50, 88, 32)
		camera.look_at(Vector3(50, 0, 32), Vector3.FORWARD)
	else:
		camera.projection = Camera3D.PROJECTION_PERSPECTIVE
		# Approach the shrine from its open eastern side as the canopy crosses the sightline.
		var shrine: Node3D = $Stops/shrine
		var distance_to_shrine := player.position.distance_to(shrine.position)
		var court_weight := 1.0 - smoothstep(4.0, 14.0, distance_to_shrine)
		var position_xz := Vector2(player.position.x, player.position.z)
		# Look past the flowering crown on the north path and along the gap between market stalls.
		var north_path := Vector2($Buildings/FlowerStone.position.x, $Buildings/FlowerStone.position.z - 3.0)
		var stall_front := Vector2($Buildings/StallNorth.position.x + 1.0, $Buildings/StallNorth.position.z + 2.0)
		var flower_weight := 1.0 - smoothstep(2.4, 5.5, position_xz.distance_to(north_path))
		var stall_weight := 1.0 - smoothstep(3.0, 8.0, position_xz.distance_to(stall_front))
		var yaw := 38.0 * court_weight - 44.0 * flower_weight + 64.0 * stall_weight
		var offset := FOLLOW_OFFSET.rotated(Vector3.UP, deg_to_rad(yaw))
		camera.position = player.position + offset
		camera.look_at(player.position + Vector3.UP * 0.6)

func update_stop() -> void:
	nearest = null
	var distance := 1.15
	for stop: Marker3D in $Stops.get_children():
		var d := Vector2(stop.position.x - player.position.x, stop.position.z - player.position.z).length()
		if d < distance:
			nearest = stop
			distance = d
	var hint := "金色圓點為走位標記"
	if nearest:
		hint = "E　確認抵達「%s」" % nearest.get_meta("title")
	$HUD/Panel/Info.text = "  槐里鎮　｜　方向鍵／WASD 移動　 Tab 全鎮俯視  \n  %s　%s  " % [hint, last_stop]

func _unhandled_key_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		if event.physical_keycode == KEY_TAB:
			overview = not overview
			update_view()
			get_viewport().set_input_as_handled()
		elif event.physical_keycode == KEY_E and nearest:
			last_stop = "已踏查　" + str(nearest.get_meta("title"))
			update_stop()
