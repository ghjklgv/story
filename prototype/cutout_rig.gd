extends RefCounted
## 部件骨架角色（Skeleton2D + Bone2D + AnimationPlayer）。
## 每個朝向各一套骨架：髖 → 軀幹（含前臂）、左右大腿 → 小腿 → 腳。
## 在 1:1 的低解析度 SubViewport 內繪製並對齊像素格，輸出給 3D 的 Sprite3D 當貼圖。
## 動畫為一般 Animation 資源（idle／walk／run），可在編輯器中打開微調；
## 之後換成 art/spine-v1/ 的高解析度部件時，骨架與動畫沿用。
const HEM_Y := 77
const BOOT_Y := 80
const HIP_Y := 70.0
const ANKLE_Y := 83.0
const THIGH := 8.0
const SHIN := 8.0
const CANVAS := Vector2i(80, 104)
const STEPS := 8

var viewport: SubViewport
var rigs: Array[Node2D] = []
var players: Array[AnimationPlayer] = []
var facing := 0
var current_anim := ""

## images：四個朝向（0 正面、1 朝右、2 背面、3 朝左）、已裁切並縮到 96 px 高的立姿圖。
func setup(images: Array, parent: Node) -> void:
	viewport = SubViewport.new()
	viewport.name = "HeroRig"
	viewport.size = CANVAS
	viewport.transparent_bg = true
	viewport.disable_3d = true
	viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	viewport.canvas_item_default_texture_filter = Viewport.DEFAULT_CANVAS_ITEM_TEXTURE_FILTER_NEAREST
	viewport.snap_2d_transforms_to_pixel = true
	viewport.snap_2d_vertices_to_pixel = true
	parent.add_child(viewport)
	for f in range(images.size()):
		build_rig(images[f], f)
	set_pose(0, "idle", 0.0)

func texture() -> Texture2D:
	return viewport.get_texture()

## gait："idle"、"walk"、"run"；phase：步態循環 0～1（idle 時忽略，依實際時間播放）。
func set_pose(new_facing: int, gait: String, phase: float) -> void:
	if new_facing != facing or current_anim == "":
		for i in range(rigs.size()): rigs[i].visible = i == new_facing
		facing = new_facing
	var player := players[facing]
	if player.current_animation != gait or current_anim != gait:
		player.play(gait)
		current_anim = gait
	if gait == "idle":
		player.speed_scale = 1.0
	else:
		player.speed_scale = 0.0
		player.seek(fposmod(phase, 1.0) * player.current_animation_length, true)

func build_rig(image: Image, f: int) -> void:
	var w := image.get_width()
	var side := f == 1 or f == 3
	var ahead := 1.0 if f == 1 else (-1.0 if f == 3 else 0.0)
	var origin := Vector2(floorf((CANVAS.x - w) * 0.5), 4.0)
	var rig := Node2D.new()
	rig.name = "Facing%d" % f
	viewport.add_child(rig)
	rigs.append(rig)
	var skeleton := Skeleton2D.new()
	skeleton.name = "Skeleton2D"
	rig.add_child(skeleton)

	# ---------- 部件切割 ----------
	var torso := Image.create(w, 96, false, Image.FORMAT_RGBA8)
	var arm_a := Image.create(w, 96, false, Image.FORMAT_RGBA8)
	var arm_b := Image.create(w, 96, false, Image.FORMAT_RGBA8)
	for y in range(HEM_Y):
		for x in range(w):
			var c := image.get_pixel(x, y)
			if c.a < 0.3: continue
			c.a = 1.0
			var nx := float(x) / w
			if not side and y >= 44 and y <= 61 and nx < 0.30: arm_a.set_pixel(x, y, c)
			elif not side and y >= 44 and y <= 61 and nx > 0.73: arm_b.set_pixel(x, y, c)
			else: torso.set_pixel(x, y, c)
	if side:
		# 側面：以膚色找出手連同 1 px 袖口，空位以內側布料補上
		var hand := {}
		for y in range(46, 63):
			for x in range(w):
				var c := torso.get_pixel(x, y)
				if c.a > 0.5 and c.r > 0.58 and c.r > c.g and c.g > c.b and c.r - c.b > 0.18: hand[Vector2i(x, y)] = true
		var grown := hand.duplicate()
		for p in hand.keys():
			for d in [Vector2i(1,0), Vector2i(-1,0), Vector2i(0,1), Vector2i(0,-1)]:
				var q: Vector2i = p + d
				if q.x >= 0 and q.x < w and torso.get_pixel(q.x, q.y).a > 0.5: grown[q] = true
		for p in grown.keys(): arm_a.set_pixel(p.x, p.y, torso.get_pixel(p.x, p.y))
		for p in grown.keys():
			var filled := Color(0, 0, 0, 0)
			for k in range(1, 5):
				var q: Vector2i = p + Vector2i(-int(ahead) * k, 0)
				if q.x < 0 or q.x >= w: break
				if not grown.has(q) and torso.get_pixel(q.x, q.y).a > 0.5:
					filled = torso.get_pixel(q.x, q.y)
					break
			torso.set_pixel(p.x, p.y, filled)
	var boots: Array[Image] = []
	var legs_x: Array[float] = []
	var ranges := [[0, w / 2], [w / 2, w]] if not side else [[0, w], [0, w]]
	for r in ranges:
		var boot := Image.create(w, 96, false, Image.FORMAT_RGBA8)
		var sum := 0.0
		var count := 0
		for y in range(BOOT_Y, 96):
			for x in range(r[0], r[1]):
				var c := image.get_pixel(x, y)
				if c.a < 0.3: continue
				c.a = 1.0
				boot.set_pixel(x, y, c)
				if y < BOOT_Y + 6:
					sum += x
					count += 1
		boots.append(boot)
		legs_x.append(sum / count if count > 0 else (r[0] + r[1]) * 0.5)
	var trouser := Color(0.16, 0.15, 0.20)
	var tally := Vector3.ZERO
	var n := 0
	for y in range(HEM_Y - 1, BOOT_Y + 1):
		for x in range(w):
			var c := image.get_pixel(x, y)
			if c.a > 0.5 and c.get_luminance() < 0.35:
				tally += Vector3(c.r, c.g, c.b)
				n += 1
	if n > 0: trouser = Color(tally.x / n, tally.y / n, tally.z / n)
	var thigh_img := limb_image(4 if side else 3, int(THIGH) + 3, trouser)
	var shin_img := limb_image(4 if side else 3, int(SHIN) + 2, trouser)

	# ---------- 骨架 ----------
	var hip_src := Vector2(w * 0.5, HIP_Y)
	var hip := bone(skeleton, "hip", origin + hip_src)
	var trunk := bone(hip, "torso", Vector2.ZERO)
	sprite(trunk, torso, -hip_src, 0)
	var arm_pivots := [Vector2(w * 0.15, 44), Vector2(w * 0.85, 44)] if not side else [Vector2(w * 0.5, 46)]
	var arm_imgs := [arm_a, arm_b] if not side else [arm_a]
	var arms: Array[Bone2D] = []
	for i in range(arm_imgs.size()):
		var arm := bone(trunk, "arm%d" % i, arm_pivots[i] - hip_src)
		sprite(arm, arm_imgs[i], -arm_pivots[i], 2)
		arms.append(arm)
	var thighs: Array[Bone2D] = []
	var shins: Array[Bone2D] = []
	var feet: Array[Bone2D] = []
	for leg in range(2):
		var hip_x := legs_x[leg] + (0.0 if side else (1.0 if leg == 0 else -1.0)) - (ahead if side else 0.0)
		var dim := 0.68 if side and leg == 0 else 1.0
		var layer := -2 if side and leg == 0 else -1
		var thigh := bone(hip, "thigh%d" % leg, Vector2(hip_x - hip_src.x, 0))
		sprite(thigh, thigh_img, Vector2(-thigh_img.get_width() * 0.5, -1), layer, dim)
		var shin := bone(thigh, "shin%d" % leg, Vector2(0, THIGH))
		sprite(shin, shin_img, Vector2(-shin_img.get_width() * 0.5, -1), layer, dim)
		var foot := bone(shin, "foot%d" % leg, Vector2(0 if side else legs_x[leg] - hip_x, SHIN))
		sprite(foot, boots[leg], -Vector2(legs_x[leg], ANKLE_Y), layer, dim)
		thighs.append(thigh)
		shins.append(shin)
		feet.append(foot)

	# ---------- 動畫 ----------
	var player := AnimationPlayer.new()
	player.name = "AnimationPlayer"
	rig.add_child(player)
	var library := AnimationLibrary.new()
	for gait in ["walk", "run"]:
		library.add_animation(gait, gait_animation(gait == "run", side, ahead, hip_src, legs_x, thighs, shins, feet, arms, rig))
	library.add_animation("idle", idle_animation(rig, trunk, arms, thighs, shins, feet, hip, side, ahead, hip_src, legs_x))
	player.add_animation_library("", library)
	players.append(player)

func gait_animation(run: bool, side: bool, ahead: float, hip_src: Vector2, legs_x: Array[float], thighs: Array[Bone2D], shins: Array[Bone2D], feet: Array[Bone2D], arms: Array[Bone2D], rig: Node2D) -> Animation:
	var anim := Animation.new()
	anim.length = 1.0
	anim.loop_mode = Animation.LOOP_LINEAR
	var hip: Bone2D = thighs[0].get_parent()
	var tracks := {}
	for step in range(STEPS + 1):
		var t := float(step) / STEPS
		var phase := t * TAU
		var swing := sin(phase)
		var sink := roundf(absf(swing) * (3.0 if run else 1.5)) - (1.0 if run else 0.0)
		var sway := roundf(sin(phase)) if not side and not run else 0.0
		var lean := ahead * (2.0 if run else 1.0)
		var shift := Vector2(sway + lean, sink)
		key(anim, tracks, rig, hip, "position", t, hip.get_meta("rest_position") + shift)
		for leg in range(2):
			var leg_phase := phase + (PI if leg == 1 else 0.0)
			var lift := maxf(0.0, cos(leg_phase)) * ((5.5 if run else 3.0) if side else (6.0 if run else 3.5))
			var stride_x := sin(leg_phase) * (9.5 if run else 6.5) * ahead if side else 0.0
			var hip_pt := Vector2(thighs[leg].get_meta("rest_position").x + hip_src.x, HIP_Y) + shift
			var ankle := Vector2(legs_x[leg] + stride_x, ANKLE_Y - lift)
			if side:
				var knee := solve_knee(hip_pt, ankle, THIGH, SHIN, Vector2(ahead, 0))
				var a1 := (knee - hip_pt).angle() - PI / 2.0
				var a2 := (ankle - knee).angle() - PI / 2.0
				key(anim, tracks, rig, thighs[leg], "rotation", t, a1)
				key(anim, tracks, rig, shins[leg], "rotation", t, a2 - a1)
				var toe := clampf(-cos(leg_phase) * (0.4 if run else 0.25), -0.4, 0.4) * ahead
				key(anim, tracks, rig, feet[leg], "rotation", t, -a2 + toe)
			else:
				# 正背面：腿朝鏡頭彎，畫面上表現為縮短抬起，不在平面內旋轉。
				var span := maxf(4.0, ankle.y - hip_pt.y)
				var k := span / (THIGH + SHIN)
				key(anim, tracks, rig, thighs[leg], "scale", t, Vector2(1, k))
				key(anim, tracks, rig, shins[leg], "position", t, Vector2(0, THIGH * k))
				key(anim, tracks, rig, shins[leg], "scale", t, Vector2(1, 1.0))
				key(anim, tracks, rig, feet[leg], "position", t, Vector2(feet[leg].get_meta("rest_position").x, SHIN * k))
				key(anim, tracks, rig, thighs[leg], "position", t, thighs[leg].get_meta("rest_position") + Vector2(0, 0))
		var amp := 2.0 if run else 1.0
		for i in range(arms.size()):
			var arm := arms[i]
			var offset := Vector2.ZERO
			if side:
				offset.x = roundf(sin(phase) * (4.0 if run else 2.0)) * ahead
				if run: offset.y = -roundf(maxf(0.0, sin(phase)) * 2.0)
			else:
				var forward := -swing * (-1.0 if i == 0 else 1.0)
				offset.y = -roundf(absf(forward) * amp + maxf(0.0, forward) * amp)
				offset.x = roundf(maxf(0.0, forward) * amp) * (1.0 if i == 0 else -1.0)
			key(anim, tracks, rig, arm, "position", t, arm.get_meta("rest_position") + offset)
	return anim

func idle_animation(rig: Node2D, trunk: Bone2D, arms: Array[Bone2D], thighs: Array[Bone2D], shins: Array[Bone2D], feet: Array[Bone2D], hip: Bone2D, side: bool, ahead: float, hip_src: Vector2, legs_x: Array[float]) -> Animation:
	var anim := Animation.new()
	anim.length = 2.4
	anim.loop_mode = Animation.LOOP_LINEAR
	var tracks := {}
	for t in [0.0, 1.2, 2.4]:
		var breath := -1.0 if t == 1.2 else 0.0
		key(anim, tracks, rig, hip, "position", t, hip.get_meta("rest_position"))
		key(anim, tracks, rig, trunk, "position", t, Vector2(0, breath))
		for arm in arms: key(anim, tracks, rig, arm, "position", t, arm.get_meta("rest_position") + Vector2(0, breath))
		for leg in range(2):
			# 站姿：膝蓋微彎、腳踩回原位
			var hip_pt := Vector2(thighs[leg].get_meta("rest_position").x + hip_src.x, HIP_Y)
			var ankle := Vector2(legs_x[leg], ANKLE_Y)
			if side:
				var knee := solve_knee(hip_pt, ankle, THIGH, SHIN, Vector2(ahead, 0))
				var a1 := (knee - hip_pt).angle() - PI / 2.0
				var a2 := (ankle - knee).angle() - PI / 2.0
				key(anim, tracks, rig, thighs[leg], "rotation", t, a1)
				key(anim, tracks, rig, shins[leg], "rotation", t, a2 - a1)
				key(anim, tracks, rig, feet[leg], "rotation", t, -a2)
			else:
				var k := (ANKLE_Y - HIP_Y) / (THIGH + SHIN)
				key(anim, tracks, rig, thighs[leg], "scale", t, Vector2(1, k))
				key(anim, tracks, rig, shins[leg], "position", t, Vector2(0, THIGH * k))
				key(anim, tracks, rig, feet[leg], "position", t, Vector2(feet[leg].get_meta("rest_position").x, SHIN * k))
	return anim

func key(anim: Animation, tracks: Dictionary, rig: Node2D, node: Node, property: String, t: float, value: Variant) -> void:
	var path := NodePath("%s:%s" % [rig.get_path_to(node), property])
	if not tracks.has(path):
		var track := anim.add_track(Animation.TYPE_VALUE)
		anim.track_set_path(track, path)
		anim.track_set_interpolation_type(track, Animation.INTERPOLATION_CUBIC)
		anim.value_track_set_update_mode(track, Animation.UPDATE_CONTINUOUS)
		tracks[path] = track
	anim.track_insert_key(tracks[path], t, value)

func bone(parent: Node, bone_name: String, at: Vector2) -> Bone2D:
	var b := Bone2D.new()
	b.name = bone_name
	b.position = at
	b.set_autocalculate_length_and_angle(false)
	b.set_length(4.0)
	b.set_bone_angle(PI / 2.0)
	b.rest = b.transform
	b.set_meta("rest_position", at)
	parent.add_child(b)
	return b

func sprite(parent: Node, image: Image, offset: Vector2, layer: int, brightness := 1.0) -> Sprite2D:
	var s := Sprite2D.new()
	s.texture = ImageTexture.create_from_image(image)
	s.centered = false
	s.offset = offset
	s.z_index = layer
	if brightness < 1.0: s.modulate = Color(brightness, brightness, brightness)
	parent.add_child(s)
	return s

## 褲管：上端圓、帶外框的小矩形，樞紐在上緣中央。
static func limb_image(width: int, length: int, fill: Color) -> Image:
	var edge := fill.darkened(0.55)
	var img := Image.create(width + 2, length, false, Image.FORMAT_RGBA8)
	for y in range(length):
		for x in range(width + 2):
			var border := x == 0 or x == width + 1 or ((y == 0 or y == length - 1) and (x == 1 or x == width))
			if (y == 0 or y == length - 1) and (x == 0 or x == width + 1): continue
			img.set_pixel(x, y, edge if border else fill)
	return img

static func solve_knee(hip: Vector2, ankle: Vector2, a: float, b: float, bend: Vector2) -> Vector2:
	var d := hip.distance_to(ankle)
	var dir := (ankle - hip).normalized() if d > 0.001 else Vector2.DOWN
	d = clampf(d, 0.001, a + b - 0.001)
	var x := (a * a - b * b + d * d) / (2.0 * d)
	var h := sqrt(maxf(0.0, a * a - x * x))
	var normal := Vector2(-dir.y, dir.x)
	if normal.dot(bend) < 0: normal = -normal
	return hip + dir * x + normal * h
