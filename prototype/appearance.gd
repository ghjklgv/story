extends RefCounted
## 外觀只影響呈現，不更改性格、戰鬥數值或角色性別。

const HAIR := ["束髮", "短髮", "雙髻", "馬尾", "披髮"]
const BODY := ["纖瘦", "勻稱", "豐滿", "肥胖", "壯碩"]
# 陣列索引同時是存檔 ID；選單另外依尺寸排序。
const BUST := ["平（XS）", "小（S）", "適中（M）", "大（XXL）", "超大（5XL）", "標準豐滿（L）"]
const GENERAL_BUST_IDS := [0, 1, 2, 5, 3]
const BUST_CM := [82, 98, 114, 126, 138, 120]
const PROJECTION_CM := [12.3, 22.5, 31.0, 33.5, 40.5, 34.0]
const SPECIAL_BUST_INDEX := 4
const ARMOR := ["無外甲", "皮甲", "札甲"]
const CLOAK := ["無披風", "短披肩", "長披風"]
const WEAPON := ["空手", "佩劍", "佩刀", "長棍"]
const GLOVES := ["無護腕", "布護腕", "皮護腕"]
const BOOTS := ["布鞋", "短靴", "長靴"]
const OUTFIT := ["短褐", "交領長衫", "練功勁裝"]
const SKINS := ["f2d4b4", "dfb98f", "c99670", "ad7958", "825940"]
const HAIRS := ["252b2b", "49372c", "775337", "a68252", "c9c7bb", "444e65"]
const CLOTHES := ["8e463b", "3f696b", "496343", "53617d", "b3976d", "403e48"]
const ACCENTS := ["d4b47a", "ded5ba", "6f998d", "af5c4d", "777eab", "45423b"]
const KEYS := ["hair", "body", "outfit", "skin", "hair_color", "cloth_color", "accent_color", "bust", "armor", "cloak", "weapon", "gloves", "boots"]
const LIMITS := [5, 5, 3, 5, 6, 6, 6, 6, 3, 3, 4, 3, 3]

static func defaults() -> Dictionary:
	return {"hair": 0, "body": 1, "outfit": 0, "skin": 1, "hair_color": 0, "cloth_color": 0, "accent_color": 0, "bust": 2, "armor": 0, "cloak": 0, "weapon": 0, "gloves": 0, "boots": 0}

static func upgrade(value: Dictionary) -> Dictionary:
	var look := defaults()
	for key in KEYS:
		if value.has(key):
			look[key] = value[key]
	return look

## 性格取自遊戲五軸；只推導外觀，不反向改寫能力。
static func resolve(look: Dictionary, traits: Dictionary = {}, gender := "male", age := 8) -> Dictionary:
	var adult := age >= 18
	var body := int(look.body) if adult else 1
	var bust := int(look.bust) if adult and gender == "female" else 0
	var order := clampf(float(traits.get("trait_order", 0)), -100, 100)
	var temper := clampf(float(traits.get("trait_temper", 0)), -100, 100)
	var guile := clampf(float(traits.get("trait_guile", 0)), -100, 100)
	var heart := clampf(float(traits.get("trait_heart", 0)), -100, 100)
	var mercy := clampf(float(traits.get("trait_mercy", 0)), -100, 100)
	var fit := "整襟束帶" if order <= -40 else ("斜襟垂帶" if order >= 40 else "交領常服")
	var posture := "沉肩收袖" if temper <= -40 else ("展肩挽袖" if temper >= 40 else "自然垂袖")
	var cut := "寬肩收腰" if body == 4 else ("寬裁順褶" if body in [2, 3] else "窄裁直襬")
	if adult and gender == "female" and bust >= 3:
		cut = "立體裁片・腰身分裁" if body == 0 else "加寬胸裁・順身衣褶"
	if int(look.armor) != 0:
		cut += "・分片外甲"
	return {"adult": adult, "body": body, "bust": bust, "width": [0.85, 1.0, 1.16, 1.34, 1.23][body], "waist": [0.76, 0.94, 1.18, 1.40, 0.92][body], "chest": 1.0 + (BUST_CM[bust] - BUST_CM[0]) / 140.0, "order": order, "temper": temper, "guile": guile, "heart": heart, "mercy": mercy, "description": cut + "\n" + fit + "・" + posture}

static func valid(value: Variant) -> bool:
	if not value is Dictionary:
		return false
	for i in range(KEYS.size()):
		var number: Variant = value.get(KEYS[i])
		if not (number is int or number is float):
			return false
		if not is_finite(float(number)) or number < 0 or number >= LIMITS[i] or number != int(number):
			return false
	return true

static func random_look() -> Dictionary:
	var look := defaults()
	for i in range(KEYS.size()):
		var limit := GENERAL_BUST_IDS.size() if KEYS[i] == "bust" else int(LIMITS[i])
		var index := randi_range(0, limit - 1)
		look[KEYS[i]] = GENERAL_BUST_IDS[index] if KEYS[i] == "bust" else index
	return look

static func canonical(value: Dictionary) -> Dictionary:
	var look := defaults()
	for key in KEYS:
		look[key] = int(value[key])
	return look

static func polygon(canvas: CanvasItem, points: Array, color: Color) -> void:
	canvas.draw_colored_polygon(PackedVector2Array(points), color)

## 腳底原點；預覽和場景共用同一套分層紙娃娃。
static func paint(canvas: CanvasItem, look: Dictionary, origin: Vector2, zoom: float, facing := 0, stride := 0.0, traits: Dictionary = {}, gender := "male", age := 8) -> void:
	if age >= 18:
		paint_adult(canvas, look, origin, zoom, facing, stride, traits, gender, age)
		return
	var model := resolve(look, traits, gender, age)
	var skin := Color(SKINS[int(look.skin)])
	var hair := Color(HAIRS[int(look.hair_color)])
	var cloth := Color(CLOTHES[int(look.cloth_color)])
	var accent := Color(ACCENTS[int(look.accent_color)])
	var width := 1.0
	var sideways := facing == 1 or facing == 3
	var back := facing == 2
	var flip := -1.0 if facing == 3 else 1.0
	canvas.draw_set_transform(origin, 0, Vector2(zoom * flip * width * (0.72 if sideways else 1.0), zoom))
	canvas.draw_set_transform(origin + Vector2(0, 2 * zoom), 0, Vector2(zoom * width * 1.6, zoom * 0.35))
	canvas.draw_circle(Vector2.ZERO, 22, Color(0, 0, 0, 0.19))
	canvas.draw_set_transform(origin, 0, Vector2(zoom * flip * width * (0.72 if sideways else 1.0), zoom))
	var swing := sin(stride) * 4.0
	var hair_style := int(look.hair)
	paint_back_gear(canvas, look, 1.0, -91.0)
	if hair_style == 3:
		polygon(canvas, [Vector2(9, -121), Vector2(29, -111), Vector2(23, -62), Vector2(12, -81)], hair)
	elif hair_style == 4:
		polygon(canvas, [Vector2(-19, -123), Vector2(19, -123), Vector2(26, -60), Vector2(-25, -60)], hair)
	# 鞋、褲與衣襬。
	canvas.draw_line(Vector2(-10, -36), Vector2(-10 + swing, -5), cloth.darkened(0.35), 13)
	canvas.draw_line(Vector2(10, -36), Vector2(10 - swing, -5), cloth.darkened(0.27), 13)
	canvas.draw_line(Vector2(-17 + swing, -4), Vector2(-6 + swing, -4), Color("292e2c"), 8)
	canvas.draw_line(Vector2(4 - swing, -4), Vector2(17 - swing, -4), Color("292e2c"), 8)
	var hem := -20.0 if int(look.outfit) == 1 else -39.0
	var drape := 5.0 if model.order >= 40 else 0.0
	var sleeve_end := -64.0 if model.temper >= 40 else (-49.0 if model.temper <= -40 else -55.0)
	polygon(canvas, [Vector2(-19, -91), Vector2(19, -91), Vector2(26 + drape, hem), Vector2(-26, hem)], cloth)
	polygon(canvas, [Vector2(-19, -91), Vector2(-33, -84), Vector2(-34 - swing, sleeve_end), Vector2(-20, sleeve_end + 2)], cloth.darkened(0.08))
	polygon(canvas, [Vector2(19, -91), Vector2(33, -84), Vector2(34 + swing, sleeve_end), Vector2(20, sleeve_end + 2)], cloth.lightened(0.05))
	canvas.draw_circle(Vector2(-28 - swing, -51), 6, skin)
	canvas.draw_circle(Vector2(28 + swing, -51), 6, skin)
	canvas.draw_rect(Rect2(-6, -103, 12, 16), skin)
	if not back:
		polygon(canvas, [Vector2(-11, -93), Vector2(0, -78), Vector2(15, -92), Vector2(8, -94), Vector2(0, -86), Vector2(-6, -96)], accent)
		canvas.draw_line(Vector2(0, -78), Vector2(-11, -61), cloth.darkened(0.24), 2)
		if model.order <= -40:
			canvas.draw_line(Vector2(2, -79), Vector2(18, -63), accent, 2)
	canvas.draw_rect(Rect2(-23, -63, 46, 7), accent)
	if model.order >= 40:
		canvas.draw_line(Vector2(19, -59), Vector2(29, -31), accent, 3)
	if model.guile >= 40:
		canvas.draw_rect(Rect2(14, -60, 12, 16), cloth.darkened(0.35))
	if model.heart <= -40:
		canvas.draw_line(Vector2(-16, -59), Vector2(-16, -40), accent, 2)
		canvas.draw_circle(Vector2(-16, -39), 3, accent)
	if model.mercy <= -40:
		canvas.draw_line(Vector2(-23, hem + 3), Vector2(23 + drape, hem + 3), accent, 2)
	if int(look.outfit) == 2:
		canvas.draw_line(Vector2(-29, -70), Vector2(-29, -57), accent.darkened(0.2), 11)
		canvas.draw_line(Vector2(29, -70), Vector2(29, -57), accent.darkened(0.2), 11)
		canvas.draw_line(Vector2(-13, -28), Vector2(-12 + swing, -12), accent, 7)
		canvas.draw_line(Vector2(13, -28), Vector2(12 - swing, -12), accent, 7)
	elif int(look.outfit) == 1:
		canvas.draw_line(Vector2(1, -56), Vector2(6, -23), cloth.darkened(0.2), 2)
	paint_front_gear(canvas, look, 1.0, 1.0, -91.0, -63.0, back)
	# 頭髮底層、臉與前額；背面不畫五官。
	canvas.draw_circle(Vector2(0, -116), 23, hair)
	canvas.draw_circle(Vector2(0, -111), 20, hair if back else skin)
	if not back:
		canvas.draw_circle(Vector2(-20, -112), 4, skin)
		canvas.draw_circle(Vector2(20, -112), 4, skin)
		if sideways:
			canvas.draw_line(Vector2(11, -114), Vector2(14, -114), hair, 3)
			polygon(canvas, [Vector2(17, -112), Vector2(24, -107), Vector2(17, -105)], skin)
		else:
			canvas.draw_line(Vector2(-11, -114), Vector2(-6, -114), hair, 2.5)
			canvas.draw_line(Vector2(6, -114), Vector2(11, -114), hair, 2.5)
		canvas.draw_line(Vector2(-3, -102), Vector2(4, -102), skin.darkened(0.3), 1.5)
	if hair_style == 1:
		polygon(canvas, [Vector2(-23, -117), Vector2(-18, -134), Vector2(12, -138), Vector2(23, -121), Vector2(7, -124), Vector2(0, -116), Vector2(-4, -126)], hair)
	else:
		canvas.draw_arc(Vector2(0, -117), 21, PI, TAU, 24, hair, 9, true)
		if hair_style == 0:
			canvas.draw_circle(Vector2(0, -141), 10, hair)
			canvas.draw_line(Vector2(-8, -138), Vector2(8, -138), accent, 4)
		elif hair_style == 2:
			canvas.draw_circle(Vector2(-23, -129), 11, hair)
			canvas.draw_circle(Vector2(23, -129), 11, hair)
			canvas.draw_line(Vector2(-27, -120), Vector2(-27, -107), accent, 3)
			canvas.draw_line(Vector2(27, -120), Vector2(27, -107), accent, 3)
		elif hair_style == 4:
			canvas.draw_line(Vector2(-19, -124), Vector2(-18, -92), hair, 7)
			canvas.draw_line(Vector2(19, -124), Vector2(18, -92), hair, 7)
	canvas.draw_set_transform(Vector2.ZERO)

static func paint_back_gear(canvas: CanvasItem, look: Dictionary, width: float, top: float) -> void:
	var accent := Color(ACCENTS[int(look.accent_color)])
	if int(look.cloak) > 0:
		var hem := -18.0 if int(look.cloak) == 2 else top + 60
		polygon(canvas, [Vector2(-28 * width, top), Vector2(28 * width, top), Vector2(42 * width, hem), Vector2(-42 * width, hem)], accent.darkened(0.4))
		canvas.draw_line(Vector2(-23 * width, top + 8), Vector2(-31 * width, hem - 4), accent.darkened(0.2), 2)
	if int(look.weapon) > 0:
		var x := -38.0 * width
		if int(look.weapon) == 3:
			canvas.draw_line(Vector2(x, top - 40), Vector2(x - 8, -6), Color("9d7952"), 5)
		else:
			canvas.draw_line(Vector2(x, top + 12), Vector2(x - 10, -18), Color("303e42"), 8 if int(look.weapon) == 2 else 5)
			canvas.draw_line(Vector2(x + 2, top + 6), Vector2(x + 5, top - 12), accent, 5)
			canvas.draw_line(Vector2(x - 8, top + 4), Vector2(x + 10, top + 8), accent, 3)

static func paint_front_gear(canvas: CanvasItem, look: Dictionary, width: float, waist: float, top: float, belt: float, back: bool) -> void:
	var accent := Color(ACCENTS[int(look.accent_color)])
	var armor := int(look.armor)
	if armor > 0:
		var color := Color("654e3a") if armor == 1 else Color("6c7b7c")
		polygon(canvas, [Vector2(-20 * width, top + 3), Vector2(20 * width, top + 3), Vector2(23 * waist, belt), Vector2(-23 * waist, belt)], color)
		if armor == 2:
			for y in range(int(top + 12), int(belt), 9):
				canvas.draw_line(Vector2(-18 * width, y), Vector2(18 * width, y), color.darkened(0.35), 2)
			for x in [-12, 0, 12]:
				canvas.draw_line(Vector2(x * width, top + 6), Vector2(x * waist, belt), color.lightened(0.15), 1)
		elif not back:
			canvas.draw_line(Vector2(-15 * width, top + 5), Vector2(16 * waist, belt - 3), accent.darkened(0.2), 4)
		canvas.draw_rect(Rect2(-24 * waist, belt, 48 * waist, 6), accent)
	if int(look.gloves) > 0:
		var color := accent if int(look.gloves) == 1 else Color("654e3a")
		canvas.draw_line(Vector2(-30 * width, belt + 5), Vector2(-30 * width, belt + 16), color, 10)
		canvas.draw_line(Vector2(30 * width, belt + 5), Vector2(30 * width, belt + 16), color, 10)
	if int(look.boots) > 0:
		var height := 19.0 if int(look.boots) == 2 else 10.0
		for x in [-11, 11]:
			canvas.draw_line(Vector2(x, -height), Vector2(x, -5), Color("393b35"), 12)

static func paint_adult(canvas: CanvasItem, look: Dictionary, origin: Vector2, zoom: float, facing: int, stride: float, traits: Dictionary, gender: String, age: int) -> void:
	var model := resolve(look, traits, gender, age)
	var width: float = model.width
	var waist: float = model.waist
	var skin := Color(SKINS[int(look.skin)])
	var hair := Color(HAIRS[int(look.hair_color)])
	var cloth := Color(CLOTHES[int(look.cloth_color)])
	var accent := Color(ACCENTS[int(look.accent_color)])
	var side := facing in [1, 3]
	var back := facing == 2
	var flip := -1.0 if facing == 3 else 1.0
	canvas.draw_set_transform(origin + Vector2(0, 3 * zoom), 0, Vector2(zoom * 1.7, zoom * 0.32))
	canvas.draw_circle(Vector2.ZERO, 22 * width, Color(0, 0, 0, 0.2))
	canvas.draw_set_transform(origin, 0, Vector2(zoom * flip * (0.65 if side else 1.0), zoom))
	if int(look.hair) in [3, 4]:
		polygon(canvas, [Vector2(-17, -190), Vector2(18, -190), Vector2(25, -127), Vector2(10 if int(look.hair) == 3 else -23, -135)], hair)
	paint_back_gear(canvas, look, width, -157)
	var swing := sin(stride) * 5.0
	for sign_value in [-1, 1]:
		canvas.draw_line(Vector2(sign_value * 11 * waist, -67), Vector2(sign_value * 12 + swing * sign_value, -7), cloth.darkened(0.3), 14 * width)
		canvas.draw_line(Vector2(sign_value * 12 - 4 + swing * sign_value, -4), Vector2(sign_value * 12 + 6 + swing * sign_value, -4), Color("292e2c"), 8)
	var shoulder := 24.0 * width
	var chest := 23.0 * width * float(model.chest)
	var waist_width := 23.0 * waist
	var hem := -22.0 if int(look.outfit) == 1 else -68.0
	var drape := 8.0 if model.order >= 40 else 0.0
	# 整件衣服由肩、胸、腰、衣襬四段裁片生成；胸型只改衣物輪廓和褶線。
	var projection := float(PROJECTION_CM[model.bust] - PROJECTION_CM[0]) * 0.37 if side and not back else 0.0
	polygon(canvas, [Vector2(-shoulder, -157), Vector2(shoulder, -157), Vector2(chest + projection, -133), Vector2(waist_width, -105), Vector2(waist_width + 7 + drape, hem), Vector2(-waist_width - 7, hem), Vector2(-waist_width, -105), Vector2(-chest, -133)], cloth)
	var sleeve_end := -113.0 if model.temper >= 40 else (-96.0 if model.temper <= -40 else -101.0)
	for sign_value in [-1, 1]:
		var arm_x: float = sign_value * (shoulder + 11)
		polygon(canvas, [Vector2(sign_value * shoulder, -156), Vector2(arm_x, -148), Vector2(arm_x + sign_value * 4 + swing * sign_value, sleeve_end), Vector2(sign_value * shoulder, sleeve_end - 3)], cloth.darkened(0.08 if sign_value < 0 else 0.0))
		canvas.draw_line(Vector2(arm_x, sleeve_end), Vector2(arm_x + swing * sign_value, -91), skin, 9)
		canvas.draw_circle(Vector2(arm_x + swing * sign_value, -88), 5.5, skin)
	canvas.draw_rect(Rect2(-6, -169, 12, 16), skin)
	if not back:
		var offset := 7.0 if model.order >= 40 else 0.0
		polygon(canvas, [Vector2(-12, -158), Vector2(offset, -140), Vector2(15, -157), Vector2(9, -160), Vector2(offset, -149), Vector2(-7, -161)], accent)
		if model.order <= -40:
			canvas.draw_line(Vector2(1, -140), Vector2(waist_width - 2, -108), accent, 2)
		if model.bust >= 2 and int(look.armor) == 0:
			canvas.draw_polyline(PackedVector2Array([Vector2(-chest + 3, -128), Vector2(-waist_width + 7, -116), Vector2(-waist_width + 5, -109)]), cloth.darkened(0.18), 1.5, true)
			canvas.draw_polyline(PackedVector2Array([Vector2(chest - 3 + projection, -128), Vector2(waist_width - 7, -116), Vector2(waist_width - 5, -109)]), cloth.darkened(0.18), 1.5, true)
	canvas.draw_rect(Rect2(-waist_width - 1, -107, waist_width * 2 + 2, 7), accent)
	if model.order >= 40:
		canvas.draw_line(Vector2(waist_width - 3, -103), Vector2(waist_width + 12, -63), accent, 5)
	if model.guile >= 40:
		canvas.draw_rect(Rect2(waist_width - 8, -104, 13, 19), cloth.darkened(0.4))
	if model.heart <= -40:
		canvas.draw_line(Vector2(-waist_width + 6, -103), Vector2(-waist_width + 6, -77), accent, 2)
		canvas.draw_circle(Vector2(-waist_width + 6, -77), 4, accent)
	if model.mercy <= -40:
		canvas.draw_line(Vector2(-waist_width, hem + 4), Vector2(waist_width, hem + 4), accent.darkened(0.2), 2)
	paint_front_gear(canvas, look, width * float(model.chest), waist, -157, -107, back)
	# 成年頭身比例與少年版分開；髮型和裝備 ID 共用。
	canvas.draw_circle(Vector2(0, -181), 19, hair)
	canvas.draw_circle(Vector2(0, -176), 17, hair if back else skin)
	if not back:
		for x in ([10] if side else [-8, 8]):
			canvas.draw_line(Vector2(x - 2, -179), Vector2(x + 2, -179), hair, 2)
		canvas.draw_line(Vector2(-3, -168), Vector2(3, -168), skin.darkened(0.3), 1.5)
	if int(look.hair) == 1:
		polygon(canvas, [Vector2(-19, -182), Vector2(-14, -198), Vector2(12, -200), Vector2(20, -181), Vector2(0, -187)], hair)
	else:
		canvas.draw_arc(Vector2(0, -181), 18, PI, TAU, 20, hair, 7, true)
		if int(look.hair) == 0:
			canvas.draw_circle(Vector2(0, -202), 8, hair)
			canvas.draw_line(Vector2(-7, -199), Vector2(7, -199), accent, 3)
		elif int(look.hair) == 2:
			for x in [-20, 20]:
				canvas.draw_circle(Vector2(x, -191), 8, hair)
				canvas.draw_line(Vector2(x, -184), Vector2(x, -170), accent, 2)
	canvas.draw_set_transform(Vector2.ZERO)
