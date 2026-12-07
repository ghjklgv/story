extends RefCounted
## 初探篇兩區共用的幾何資料，供場景與存檔驗證使用。
const IDS := ["inn", "ferry"]

static func floor_for(id: String) -> PackedVector2Array:
	if id == "ferry":
		return PackedVector2Array([Vector2(95, 510), Vector2(250, 420), Vector2(390, 380), Vector2(490, 395), Vector2(695, 395), Vector2(820, 425), Vector2(925, 338), Vector2(1015, 278), Vector2(1090, 295), Vector2(1090, 315), Vector2(1010, 415), Vector2(1000, 430), Vector2(1195, 490), Vector2(1220, 560), Vector2(1195, 690), Vector2(90, 690), Vector2(60, 570)])
	return PackedVector2Array([Vector2(95, 427), Vector2(396, 366), Vector2(600, 296), Vector2(866, 305), Vector2(1035, 350), Vector2(1200, 344), Vector2(1220, 655), Vector2(1135, 690), Vector2(155, 690), Vector2(80, 585)])

static func obstacles_for(id: String) -> Array[Rect2]:
	if id == "ferry": return [Rect2(40, 650, 130, 45), Rect2(1115, 645, 100, 50), Rect2(495, 295, 190, 100)]
	return [Rect2(1065, 650, 150, 45), Rect2(15, 570, 106, 150)]

static func points_for(id: String) -> Dictionary:
	if id == "ferry": return {"return": Vector2(135, 535), "boat": Vector2(1020, 330), "cargo": Vector2(620, 430), "herb": Vector2(400, 515), "water": Vector2(825, 455)}
	return {"hostess": Vector2(365, 420), "blade": Vector2(855, 490), "board": Vector2(700, 362), "exit": Vector2(1160, 448)}

static func walkable(id: String, point: Vector2) -> bool:
	if id not in IDS or not Geometry2D.is_point_in_polygon(point, floor_for(id)): return false
	for obstacle in obstacles_for(id):
		if obstacle.grow(10).has_point(point): return false
	return true

static func valid_point(id: String, value: Variant) -> bool:
	if not value is Array or value.size() != 2: return false
	for number in value:
		if not (number is int or number is float) or not is_finite(float(number)): return false
	return walkable(id, Vector2(float(value[0]), float(value[1])))
