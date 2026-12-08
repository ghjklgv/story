extends RefCounted
## 執行期步行動畫：以既有四向立姿為上半身，雙腿改為「髖—膝—踝」兩段式骨架即時畫出，
## 膝蓋依步伐彎曲，再接回原圖靴子。不修改原美術檔案。
## 索引：0 站姿、1～8 步行（8 格一循環）、9 呼吸（上半身提起 1 px）、10～17 跑步。
const STEPS := 8
const HEM_Y := 77          # 衣襬下緣（以 96 px 高的來源圖計）
const BOOT_Y := 80         # 靴筒起點
const HIP_Y := 70.0
const ANKLE_Y := 83.0
const THIGH := 8.0
const SHIN := 8.0

static func build(source: Image, facing: int) -> Array[Texture2D]:
	var image: Image = trim(source)
	image.resize(maxi(1,roundi(image.get_width()*96.0/image.get_height())),96,Image.INTERPOLATE_NEAREST)
	var w := image.get_width()
	var side := facing == 1 or facing == 3
	var ahead := 1.0 if facing == 1 else (-1.0 if facing == 3 else 0.0)
	# 上半身分件：0 軀幹（含頭與衣襬）、5/6 左右手臂
	var parts: Array[Image] = []
	for part in range(7): parts.append(Image.create(w,96,false,Image.FORMAT_RGBA8))
	for y in range(HEM_Y):
		for x in range(w):
			var color := image.get_pixel(x,y)
			if color.a < 0.3: continue
			color.a = 1.0
			var nx := float(x)/w
			var part := 0
			# 側面時左右邊緣是馬尾與佩劍，不是手臂，不拆出來擺動。
			# 正背面：只切前臂與手（衣襬之上），上臂留在軀幹，不連帶衣襬。
			if not side and y >= 44 and y <= 61 and (nx < 0.30 or nx > 0.73): part = 5 if nx < 0.5 else 6
			parts[part].set_pixel(x,y,color)
	# 側面：以膚色找出手（y 46～62），連同外圍 1 px 袖口拆成第 5 件；
	# 留下的空位用同一列較靠身體內側的布料色補上，避免露出破洞。
	if side:
		var hand := {}
		for y in range(46, 63):
			for x in range(w):
				var c := parts[0].get_pixel(x, y)
				if c.a > 0.5 and c.r > 0.58 and c.r > c.g and c.g > c.b and c.r - c.b > 0.18: hand[Vector2i(x, y)] = true
		var grown := hand.duplicate()
		for p in hand.keys():
			for d in [Vector2i(1,0), Vector2i(-1,0), Vector2i(0,1), Vector2i(0,-1)]:
				var q: Vector2i = p + d
				if q.x >= 0 and q.x < w and parts[0].get_pixel(q.x, q.y).a > 0.5: grown[q] = true
		for p in grown.keys():
			parts[5].set_pixel(p.x, p.y, parts[0].get_pixel(p.x, p.y))
		var fill_dir := -int(ahead)
		for p in grown.keys():
			var filled := Color(0, 0, 0, 0)
			for k in range(1, 5):
				var q: Vector2i = p + Vector2i(fill_dir * k, 0)
				if q.x < 0 or q.x >= w: break
				if not grown.has(q) and parts[0].get_pixel(q.x, q.y).a > 0.5:
					filled = parts[0].get_pixel(q.x, q.y)
					break
			parts[0].set_pixel(p.x, p.y, filled)
	# 靴子：正背面左右各一隻；側面只畫了一隻，兩條腿共用、遠腿壓暗。
	var boots: Array[Image] = []
	var boot_anchor: Array[Vector2] = []
	var legs_x: Array[float] = []
	var ranges := [[0, w/2], [w/2, w]] if not side else [[0, w], [0, w]]
	for r in ranges:
		var boot := Image.create(w,96,false,Image.FORMAT_RGBA8)
		var sum := 0.0
		var count := 0
		for y in range(BOOT_Y, 96):
			for x in range(r[0], r[1]):
				var color := image.get_pixel(x,y)
				if color.a < 0.3: continue
				color.a = 1.0
				boot.set_pixel(x,y,color)
				if y < BOOT_Y + 6:
					sum += x
					count += 1
		var cx: float = sum/count if count > 0 else (r[0]+r[1])*0.5
		boots.append(boot)
		boot_anchor.append(Vector2(cx, ANKLE_Y))
		legs_x.append(cx)
	# 褲管顏色：取衣襬與靴子之間的暗色像素
	var trouser := Color(0.16,0.15,0.20)
	var tally := Vector3.ZERO
	var n := 0
	for y in range(HEM_Y-1, BOOT_Y+1):
		for x in range(w):
			var c := image.get_pixel(x,y)
			if c.a > 0.5 and c.get_luminance() < 0.35:
				tally += Vector3(c.r,c.g,c.b)
				n += 1
	if n > 0: trouser = Color(tally.x/n, tally.y/n, tally.z/n)
	var outline := trouser.darkened(0.55)
	var result: Array[Texture2D] = []
	# 先產生 0～9（站姿、步行、呼吸），再產生 10～17 跑步格。
	var plan: Array = []
	for step in range(-1, STEPS + 1): plan.append([step, false])
	for step in range(STEPS): plan.append([step, true])
	for entry in plan:
		var step: int = entry[0]
		var run: bool = entry[1]
		var canvas := Image.create(w+24,104,false,Image.FORMAT_RGBA8)
		var offset := Vector2(12,4)
		var walking := step >= 0 and step < STEPS
		var phase := float(step)*TAU/STEPS
		var swing := sin(phase) if walking else 0.0
		# 落地（|swing| 最大）時身體下沉，交會時回到原高度；呼吸格上提 1 px。
		# 跑步：落地下沉更多、交會時騰空上提 1 px。
		var sink := roundf(absf(swing)*1.5) if walking else (-1.0 if step == STEPS else 0.0)
		if run: sink = roundf(absf(swing)*3.0) - 1.0
		var sway := roundf(sin(phase)) if walking and not side and not run else 0.0
		var lean := ahead * (2.0 if run else 1.0) if walking else 0.0
		var body_shift := Vector2(sway + lean, sink)
		# 兩條腿相位差半圈；側面時 0 號是遠腿（先畫、壓暗）。
		for leg in [0, 1]:
			var leg_phase := phase + (PI if leg == 1 else 0.0)
			var stride_x := 0.0
			var lift := 0.0
			if walking:
				if side:
					stride_x = sin(leg_phase) * (9.5 if run else 6.5) * ahead
					lift = maxf(0.0, cos(leg_phase)) * (5.5 if run else 3.0)
				else:
					lift = maxf(0.0, cos(leg_phase)) * (6.0 if run else 3.5)
			var hip := Vector2(legs_x[leg] + (1.0 if leg == 0 else -1.0), HIP_Y) + body_shift
			if side: hip = Vector2(legs_x[leg] - ahead, HIP_Y) + body_shift
			var ankle := Vector2(legs_x[leg] + stride_x, ANKLE_Y - lift)
			# 膝蓋方向：側面朝前，正背面微微外張
			var bend := Vector2(ahead, 0.0) if side else Vector2(-1.0 if leg == 0 else 1.0, 0.0)
			var knee := solve_knee(hip, ankle, THIGH, SHIN, bend)
			# 正背面時膝蓋其實朝向鏡頭，畫面上幾乎不橫移；只保留 30% 外張，避免 O 型腿。
			if not side: knee = (hip + ankle) * 0.5 + (knee - (hip + ankle) * 0.5) * 0.3
			var dim := 0.68 if side and leg == 0 else 1.0
			var cloth := trouser.darkened(1.0 - dim)
			var thick := 2.1 if side else 1.7
			draw_limb(canvas, hip + offset, knee + offset, thick, cloth, outline)
			draw_limb(canvas, knee + offset, ankle + offset, thick - 0.3, cloth, outline)
			var boot_angle := 0.0
			if side and walking: boot_angle = clampf(-cos(leg_phase) * (0.4 if run else 0.25), -0.4, 0.4) * ahead
			stamp(canvas, boots[leg], boot_anchor[leg], boot_angle, offset + (ankle - boot_anchor[leg]), dim)
		# 上半身：軀幹，再疊手臂（前後擺動）
		stamp(canvas, parts[0], Vector2(w*0.5,55), 0.0, offset + body_shift, 1.0)
		# 手臂擺動（不旋轉）：手與同側腳反向。
		# 正背面：手在擺動兩端微微提起（往前時多 1 px 並略向內收）；側面：手沿身側前後滑動。
		for part in [5, 6]:
			var shift := Vector2.ZERO
			if walking:
				var amp := 2.0 if run else 1.0
				if side:
					if part == 5: shift.x = roundf(sin(phase) * (4.0 if run else 2.0)) * ahead
					if part == 5 and run: shift.y = -roundf(maxf(0.0, sin(phase) * ahead * ahead) * 2.0)
				else:
					var arm_forward := -swing * (-1.0 if part == 5 else 1.0)
					shift.y = -roundf(absf(arm_forward) * amp + maxf(0.0, arm_forward) * amp)
					shift.x = roundf(maxf(0.0, arm_forward) * amp) * (1.0 if part == 5 else -1.0)
			stamp(canvas, parts[part], Vector2.ZERO, 0.0, offset + body_shift + shift, 1.0)
		result.append(ImageTexture.create_from_image(canvas))
	return result

## 依 alpha > 0.3 裁到人物實際範圍；生成圖周圍常有極淡的雜點，get_used_rect() 會把整格算進去，
## 人物因此縮小、手臂切點也落在人物外。
static func trim(source: Image) -> Image:
	var image: Image = source.duplicate()
	image.convert(Image.FORMAT_RGBA8)
	var min_x := image.get_width()
	var min_y := image.get_height()
	var max_x := -1
	var max_y := -1
	for y in range(image.get_height()):
		for x in range(image.get_width()):
			if image.get_pixel(x, y).a > 0.3:
				min_x = mini(min_x, x)
				min_y = mini(min_y, y)
				max_x = maxi(max_x, x)
				max_y = maxi(max_y, y)
	if max_x < 0: return image
	return image.get_region(Rect2i(min_x, min_y, max_x - min_x + 1, max_y - min_y + 1))

## 兩段式 IK：已知髖、踝與兩段長度，求膝蓋位置；距離過長時腿伸直。
static func solve_knee(hip: Vector2, ankle: Vector2, a: float, b: float, bend: Vector2) -> Vector2:
	var d := hip.distance_to(ankle)
	var dir := (ankle - hip).normalized() if d > 0.001 else Vector2.DOWN
	d = clampf(d, 0.001, a + b - 0.001)
	var x := (a*a - b*b + d*d) / (2.0*d)
	var h := sqrt(maxf(0.0, a*a - x*x))
	var normal := Vector2(-dir.y, dir.x)
	if normal.dot(bend) < 0: normal = -normal
	return hip + dir*x + normal*h

## 畫一段有外框的粗線（像素）。
static func draw_limb(target: Image, a: Vector2, b: Vector2, radius: float, fill: Color, edge: Color) -> void:
	var steps := maxi(1, int(a.distance_to(b) * 2.0))
	for pass_index in range(2):
		var r := radius + 0.75 if pass_index == 0 else radius
		var color := edge if pass_index == 0 else fill
		for k in range(steps + 1):
			var p := a.lerp(b, float(k)/steps)
			for y in range(int(p.y - r) - 1, int(p.y + r) + 2):
				for x in range(int(p.x - r) - 1, int(p.x + r) + 2):
					if x < 0 or y < 0 or x >= target.get_width() or y >= target.get_height(): continue
					if Vector2(x + 0.5, y + 0.5).distance_to(p) <= r: target.set_pixel(x, y, color)

static func stamp(target: Image, source: Image, pivot: Vector2, angle: float, offset: Vector2, brightness: float) -> void:
	for y in range(target.get_height()):
		for x in range(target.get_width()):
			var point := (Vector2(x,y)-offset-pivot).rotated(-angle)+pivot
			var sx := roundi(point.x)
			var sy := roundi(point.y)
			if sx < 0 or sy < 0 or sx >= source.get_width() or sy >= source.get_height(): continue
			var color := source.get_pixel(sx,sy)
			if color.a > 0.3:
				if brightness < 1.0: color = color.darkened(1.0 - brightness)
				target.set_pixel(x,y,color)
