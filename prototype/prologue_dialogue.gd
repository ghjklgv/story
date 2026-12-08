extends RefCounted
## 序章切片用的 .dialogue 直譯器：支援 dialogue_spec/format.md 第 1 節的語法
## （段落、台詞、選項與條件選項、if／elif／else、set、=>、do Game.xxx()、{{變數}}、演出標籤）。
## 系統呼叫不在這裡執行，交回給呼叫端（next() 回傳 {"t": "call"}）。

var blocks: Dictionary = {}
var stack: Array = []
var state: Dictionary = {}
var error := ""
var pending_choice = null
var battle_result := ""

const KEYWORDS := ["and", "or", "not", "true", "false", "null", "in"]

func load_file(path: String, variables: Dictionary) -> bool:
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		error = "讀不到劇本：" + path
		return false
	load_text(f.get_as_text(), variables)
	return error == ""

func load_text(source: String, variables: Dictionary) -> void:
	state = variables
	blocks.clear()
	stack.clear()
	error = ""
	var titles: Dictionary = {}
	var title := ""
	for raw in source.split("\n"):
		var line: String = raw.trim_suffix("\r")
		if line.begins_with("~ "):
			title = line.substr(2).strip_edges()
			titles[title] = []
		elif title != "" and line.strip_edges() != "" and not line.strip_edges().begins_with("#"):
			titles[title].append(line)
	for t in titles:
		var r := _parse(titles[t], 0, 0)
		blocks[t] = r[0]
	jump("start")

func _indent(line: String) -> int:
	return line.length() - line.lstrip("\t").length()

## 解析同一縮排層的連續行，回傳 [節點陣列, 下一行索引]
func _parse(lines: Array, start: int, depth: int) -> Array:
	var nodes: Array = []
	var i := start
	while i < lines.size():
		var raw: String = lines[i]
		var ind := _indent(raw)
		if ind < depth:
			break
		if ind > depth:
			i += 1
			continue
		var line := raw.strip_edges()
		if line.begins_with("- "):
			var opts: Array = []
			while i < lines.size() and _indent(lines[i]) == depth and String(lines[i]).strip_edges().begins_with("- "):
				var text := String(lines[i]).strip_edges().substr(2).strip_edges()
				var cond := ""
				var m := text.rfind("[if ")
				if m >= 0 and text.ends_with("]"):
					cond = text.substr(m + 4, text.length() - m - 5).strip_edges()
					text = text.substr(0, m).strip_edges()
				var r := _parse(lines, i + 1, depth + 1)
				opts.append({"text": text, "cond": cond, "body": r[0]})
				i = r[1]
			nodes.append({"t": "choices", "opts": opts})
			continue
		if line.begins_with("if ") and line.ends_with(":"):
			var branches: Array = []
			var r := _parse(lines, i + 1, depth + 1)
			branches.append({"cond": line.substr(3, line.length() - 4).strip_edges(), "body": r[0]})
			i = r[1]
			while i < lines.size() and _indent(lines[i]) == depth:
				var l2 := String(lines[i]).strip_edges()
				if l2.begins_with("elif ") and l2.ends_with(":"):
					var r2 := _parse(lines, i + 1, depth + 1)
					branches.append({"cond": l2.substr(5, l2.length() - 6).strip_edges(), "body": r2[0]})
					i = r2[1]
				elif l2 == "else:":
					var r3 := _parse(lines, i + 1, depth + 1)
					branches.append({"cond": "true", "body": r3[0]})
					i = r3[1]
				else:
					break
			nodes.append({"t": "if", "branches": branches})
			continue
		if line.begins_with("set "):
			var body := line.substr(4)
			var op := "="
			for o in ["+=", "-="]:
				if body.find(" " + o + " ") >= 0:
					op = o
			var parts := body.split(" " + op + " ", true, 1)
			nodes.append({"t": "set", "key": parts[0].strip_edges(), "op": op, "val": parts[1].strip_edges()})
		elif line.begins_with("=> "):
			nodes.append({"t": "jump", "to": line.substr(3).strip_edges()})
		elif line.begins_with("do "):
			nodes.append(_parse_call(line.substr(3).strip_edges()))
		else:
			var c := line.find(": ")
			if c > 0 and not line.substr(0, c).contains(" "):
				nodes.append({"t": "line", "who": line.substr(0, c), "text": line.substr(c + 2)})
			else:
				nodes.append({"t": "line", "who": "narrator", "text": line})
		i += 1
	return [nodes, i]

func _parse_call(src: String) -> Dictionary:
	var p := src.find("(")
	var fn := src.substr(0, p).trim_prefix("Game.")
	var inner := src.substr(p + 1, src.rfind(")") - p - 1)
	var args: Array = []
	for a in inner.split(","):
		var v := a.strip_edges()
		if v == "":
			continue
		args.append(_literal(v))
	return {"t": "call", "fn": fn, "args": args}

func _literal(v: String):
	if v.begins_with("\"") and v.ends_with("\""):
		return v.substr(1, v.length() - 2)
	if v == "true":
		return true
	if v == "false":
		return false
	if v.is_valid_int():
		return int(v)
	if v.is_valid_float():
		return float(v)
	return state.get(v, 0)

func jump(title: String) -> void:
	stack.clear()
	if title == "END":
		return
	if not blocks.has(title):
		error = "找不到段落：" + title
		return
	stack.append({"nodes": blocks[title], "i": 0})

## 取下一個需要畫面處理的步驟：line／choice／call／end
func next() -> Dictionary:
	var budget := 5000
	while budget > 0:
		budget -= 1
		if stack.is_empty():
			return {"t": "end"}
		var fr: Dictionary = stack[stack.size() - 1]
		if fr.i >= fr.nodes.size():
			stack.pop_back()
			continue
		var n: Dictionary = fr.nodes[fr.i]
		fr.i += 1
		match n.t:
			"line":
				var parsed := parse_tags(interp(n.text))
				return {"t": "line", "who": n.who, "text": parsed.text, "tags": parsed.tags}
			"set":
				_apply_set(n)
			"jump":
				jump(n.to)
			"if":
				for b in n.branches:
					if eval(b.cond):
						stack.append({"nodes": b.body, "i": 0})
						break
			"choices":
				var vis: Array = []
				for o in n.opts:
					if o.cond == "" or eval(o.cond):
						vis.append(o)
				if vis.is_empty():
					continue
				pending_choice = vis
				return {"t": "choice", "options": vis.map(func(o): return interp(o.text))}
			"call":
				return {"t": "call", "fn": n.fn, "args": n.args}
	error = "劇本迴圈過長"
	return {"t": "end"}

func choose(idx: int) -> void:
	if pending_choice == null:
		return
	var o: Dictionary = pending_choice[idx]
	pending_choice = null
	stack.append({"nodes": o.body, "i": 0})

func _apply_set(n: Dictionary) -> void:
	var v = _literal(n.val)
	match n.op:
		"=": state[n.key] = v
		"+=": state[n.key] = state.get(n.key, 0) + v
		"-=": state[n.key] = state.get(n.key, 0) - v

## 條件：用 Godot Expression 求值；未登記的變數視為 0
func eval(cond: String) -> bool:
	var src := cond.replace("Game.battle_result()", "__battle").replace("Game.recent_broken()", "0")
	var names: Array = []
	var values: Array = []
	var re := RegEx.new()
	re.compile("\"[^\"]*\"|[A-Za-z_][A-Za-z0-9_]*")
	for m in re.search_all(src):
		var tok := m.get_string()
		if tok.begins_with("\"") or tok in KEYWORDS or tok in names:
			continue
		names.append(tok)
		values.append(battle_result if tok == "__battle" else state.get(tok, 0))
	var ex := Expression.new()
	if ex.parse(src, PackedStringArray(names)) != OK:
		error = "條件解析失敗：" + cond
		return false
	var r = ex.execute(values, null, false)
	if ex.has_execute_failed():
		return false
	return bool(r)

func interp(t: String) -> String:
	var out := t
	var re := RegEx.new()
	re.compile("\\{\\{([a-z_]+)\\}\\}")
	for m in re.search_all(t):
		out = out.replace(m.get_string(), str(state.get(m.get_string(1), "")))
	return out

## 拆出 [expr=..] [sfx=..] 等演出標籤
func parse_tags(t: String) -> Dictionary:
	var tags := {}
	var re := RegEx.new()
	re.compile("\\[([a-z]+)(?:=([^\\]]*))?\\]")
	var out := t
	for m in re.search_all(t):
		if m.get_string(1) == "if":
			continue
		tags[m.get_string(1)] = m.get_string(2)
		out = out.replace(m.get_string(), "")
	return {"text": out.strip_edges(), "tags": tags}
