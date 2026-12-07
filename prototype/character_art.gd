extends RefCounted
## 同一角色 ID 對應三種顯示素材；數值留在遊戲資料，不放進美術節點。
const ROLES := {
	"player": {"name": "鄭知遠", "portrait": "res://art/street-v1/investigator.png", "exploration": "res://art/street-v1/investigator-sprites.png", "combat": "res://art/combat-v1/investigator-poses.png"},
	"blade": {"name": "渡口刀客", "portrait": "res://art/street-v1/bladefighter.png", "exploration": "res://art/street-v1/bladefighter-sprites.png", "combat": "res://art/combat-v1/bladefighter-poses.png"},
	"hostess": {"name": "掌櫃", "portrait": "res://art/street-v1/hostess.png", "exploration": "res://art/street-v1/hostess-sprites.png"}
}

static func texture(role: String, representation: String) -> Texture2D:
	return load(ROLES[role][representation])
