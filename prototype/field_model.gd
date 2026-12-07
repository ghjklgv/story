extends RefCounted
## 隊伍戰場排版與操作驗證用資料。數值僅供模擬，不作正式公式。
var units: Array[Dictionary] = []
var reserves: Array[Dictionary] = []
var herbs := 2
var tick := 0.0
var actions := 0
var log_text := "輪到知遠。選擇敵方前排，再出招。"

func _init() -> void:
	var names := ["知遠", "渡口刀客", "青衣客", "行旅", "赤衣客", "掌櫃"]
	for side in [0, 1]:
		for i in range(6):
			units.append({"id": side * 6 + i, "name": names[i] if side == 0 else ["領隊", "前鋒", "刀衛", "遊俠", "後衛", "策應"][i], "side": side, "row": 0 if i < 3 else 1, "lane": i % 3, "art": ["player", "blade", "player", "player", "blade", "hostess"][i], "hp": 100, "max_hp": 100, "inner": 60, "momentum": 0, "stagger": 0, "broken": false, "break_hits": 0, "guard": false, "extra": false, "speed": 100 - i * 5 + side * 2, "at": float(i) * 0.16 + side * 0.08, "intent": ["蓄力", "架招", "突進"][i % 3]})
	for unit in units: unit.hero = unit.id == 0
	for i in range(4):
		var reserve: Dictionary = units[i + 1].duplicate(true)
		reserve.name = ["候補一", "候補二", "候補三", "候補四"][i]
		reserve.id = -1
		reserves.append(reserve)

func hero_state() -> Dictionary:
	for unit in units + reserves:
		if unit.hero: return unit
	return {}

func can_heal(target_id: int) -> bool:
	if finished() or units[current()].side != 0 or herbs <= 0: return false
	if target_id < 0 or target_id >= units.size(): return false
	var target := units[target_id]
	return target.side == 0 and target.hp > 0 and target.hp < target.max_hp

func can_replace(index: int, slot := -1) -> bool:
	if finished() or units[current()].side != 0 or index < 0 or index >= reserves.size() or reserves[index].hp <= 0: return false
	if slot == -1: slot = current()
	return slot >= 0 and slot < units.size() and units[slot].side == 0 and (slot == current() or units[slot].hp <= 0)

func replacement_position(slot: int) -> Vector2i:
	var preferred := Vector2i(units[slot].row, units[slot].lane)
	var occupied: Array[Vector2i] = []
	for unit in living(0):
		if unit.id != slot: occupied.append(Vector2i(unit.row, unit.lane))
	if preferred not in occupied: return preferred
	var opposite := Vector2i(1 - preferred.x, preferred.y)
	if opposite not in occupied: return opposite
	for row in [0, 1]:
		for lane in range(3):
			var position := Vector2i(row, lane)
			if position not in occupied: return position
	return preferred

func living(side: int) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for unit in units:
		if unit.side == side and unit.hp > 0: result.append(unit)
	return result

func finished() -> bool:
	return living(0).is_empty() or living(1).is_empty()

func order(count := 12) -> Array[int]:
	var scheduled: Array[Dictionary] = []
	for unit in units:
		if unit.hp > 0: scheduled.append({"id": unit.id, "at": unit.at, "interval": 100.0 / unit.speed})
	var result: Array[int] = []
	while not scheduled.is_empty() and result.size() < count:
		scheduled.sort_custom(func(a: Dictionary, b: Dictionary): return a.at < b.at if a.at != b.at else a.id < b.id)
		result.append(scheduled[0].id)
		scheduled[0].at += scheduled[0].interval
	return result

func current() -> int:
	var upcoming := order(1)
	return upcoming[0] if not upcoming.is_empty() else -1

func legal_targets(actor_id: int, ranged := false) -> Array[int]:
	var actor := units[actor_id]
	var result: Array[int] = []
	var front_alive := false
	for target in living(1 - actor.side):
		if target.row == 0: front_alive = true
	for target in living(1 - actor.side):
		if ranged or target.row == 0 or not front_alive: result.append(target.id)
	return result

func position_for(id: int) -> Vector3:
	var unit := units[id]
	var x: float = 3.15 if unit.row == 0 else 6.8
	if unit.side == 0: x = -x
	return Vector3(x, 0, (unit.lane - 1) * 4.2)

func advance(actor: Dictionary, keep_extra := false) -> void:
	tick = maxf(tick, actor.at)
	actions += 1
	if not keep_extra:
		actor.extra = false
		actor.at = tick + 100.0 / actor.speed
	for side in [0, 1]:
		var has_front := false
		for unit in living(side):
			if unit.row == 0: has_front = true
		if not has_front:
			for unit in living(side): unit.row = 0

func act(action: String, target_id := -1, replacement_slot := -1) -> bool:
	if finished(): return false
	var actor := units[current()]
	var was_extra: bool = actor.extra
	if action in ["attack", "pierce", "ranged"]:
		if target_id not in legal_targets(actor.id, action == "ranged"): return false
		var cost := 12 if action in ["pierce", "ranged"] else 0
		if actor.inner < cost: return false
		actor.inner -= cost
		var target := units[target_id]
		var damage := 20 if action == "attack" else 18
		var stagger := 20
		if target.intent == "架招" and action == "pierce":
			stagger = 40
			damage += 8
		elif target.guard:
			damage = int(damage * 0.55)
		if target.broken:
			target.break_hits += 1
			damage = int(damage * (1.25 + target.break_hits * 0.15))
		target.hp = maxi(0, target.hp - damage)
		actor.momentum = mini(100, actor.momentum + 10)
		var new_break: bool = not target.broken and target.stagger + stagger >= 60
		if not target.broken: target.stagger = mini(60, target.stagger + stagger)
		if new_break:
			target.broken = true
			target.guard = false
		actor.extra = not was_extra and (new_break or target.hp <= 0)
		log_text = "%s → %s  ·  %d 傷害%s" % [actor.name, target.name, damage, " · 破綻！獲得乘勢，可追擊或接招" if actor.extra else ""]
		advance(actor, actor.extra)
	elif action == "relay":
		if not actor.extra or target_id < 0 or target_id >= units.size(): return false
		var target := units[target_id]
		if target.id == actor.id or target.side != actor.side or target.hp <= 0: return false
		target.momentum = maxi(target.momentum, actor.momentum)
		advance(actor)
		target.extra = true
		target.at = tick - 0.001
		log_text = "%s 將乘勢交給 %s。" % [actor.name, target.name]
	elif action == "heal":
		if not can_heal(target_id): return false
		var target := units[target_id]
		var amount: int = mini(25, target.max_hp - target.hp)
		target.hp += amount
		herbs -= 1
		log_text = "%s 為 %s 用藥 · 氣血 +%d · 藥包餘 %d" % [actor.name, target.name, amount, herbs]
		advance(actor)
	elif action == "replace":
		if not can_replace(target_id, replacement_slot): return false
		if replacement_slot == -1: replacement_slot = actor.id
		var outgoing: Dictionary = units[replacement_slot]
		advance(actor)
		var position := replacement_position(replacement_slot)
		var incoming: Dictionary = reserves[target_id]
		incoming.id = replacement_slot
		incoming.row = position.x
		incoming.lane = position.y
		incoming.at = actor.at if outgoing == actor else tick + 100.0 / incoming.speed
		incoming.extra = false
		incoming.guard = false
		units[replacement_slot] = incoming
		outgoing.id = -1
		outgoing.guard = false
		outgoing.extra = false
		reserves[target_id] = outgoing
		log_text = ("%s 換下倒下的 %s，%s 補入空位。" % [actor.name, outgoing.name, incoming.name]) if outgoing.hp <= 0 else ("%s 退至候補，%s 接替站位。" % [outgoing.name, incoming.name])
	elif action == "guard":
		actor.guard = true
		actor.momentum = mini(100, actor.momentum + 5)
		log_text = "%s 架招，準備接住來勢。" % actor.name
		advance(actor)
	elif action == "recover":
		actor.inner = mini(60, actor.inner + 24)
		log_text = "%s 運功回氣，內力恢復。" % actor.name
		advance(actor)
	elif action == "swap":
		for other in living(actor.side):
			if other.lane == actor.lane and other.row != actor.row:
				other.row = actor.row
				break
		actor.row = 1 - actor.row
		log_text = "%s 換至%s。" % [actor.name, "前排" if actor.row == 0 else "後排"]
		advance(actor)
	else: return false
	return true

func enemy_step() -> bool:
	if finished() or units[current()].side != 1: return false
	var actor := units[current()]
	if actor.broken:
		actor.broken = false
		actor.stagger = 0
		actor.break_hits = 0
		log_text = "%s 收住破綻，重新站穩。" % actor.name
		advance(actor)
		return true
	if actor.intent == "架招":
		actor.intent = "蓄力"
		return act("guard")
	var candidates := legal_targets(actor.id, actor.intent == "突進")
	if candidates.is_empty(): return false
	var target: Dictionary = units[candidates[0]]
	for candidate_id in candidates:
		var candidate: Dictionary = units[candidate_id]
		if actor.intent == "突進" and candidate.row == 1:
			target = candidate
			break
		if candidate.hp < target.hp: target = candidate
	var damage := 25 if actor.intent == "蓄力" else 18
	var counter_break := false
	if target.guard:
		damage = int(damage * 0.4)
		target.momentum = mini(100, target.momentum + 15)
		actor.stagger = mini(60, actor.stagger + 30)
		if actor.stagger >= 60:
			actor.broken = true
			target.extra = true
			counter_break = true
		target.guard = false
	target.hp = maxi(0, target.hp - damage)
	log_text = "%s%s → %s  ·  %d 傷害" % [actor.name, actor.intent, target.name, damage]
	actor.intent = "架招" if actor.intent == "突進" else "突進"
	advance(actor)
	if counter_break: target.at = tick - 0.001
	return true
