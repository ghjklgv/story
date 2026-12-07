extends RefCounted
## 僅支援開蒙所用語法；其他語法明確報錯，不作完整 Dialogue Manager 替代。

var blocks: Dictionary = {}
var queue: Array = []
var state: Dictionary
var error := ""

func load_text(source: String, variables: Dictionary) -> void:
	state = variables
	blocks.clear()
	queue.clear()
	error = ""
	var title := ""
	for raw in source.split("\n"):
		var line: String = raw.trim_suffix("\r")
		if line.begins_with("~ "):
			title = line.substr(2).strip_edges()
			blocks[title] = []
		elif not title.is_empty() and not line.strip_edges().is_empty() and not line.begins_with("#"):
			blocks[title].append(line)
	jump("start")

func jump(title: String) -> void:
	if title == "END":
		queue.clear()
	elif blocks.has(title):
		queue = blocks[title].duplicate()
	else:
		error = "找不到段落：" + title
		queue.clear()

func indent(line: String) -> int:
	return line.length() - line.lstrip("\t").length()

func take_body(depth: int) -> Array:
	var body: Array = []
	while not queue.is_empty() and indent(queue[0]) > depth:
		body.append(String(queue.pop_front()).substr(depth + 1))
	return body

func next() -> Dictionary:
	var budget := 1000
	while not queue.is_empty() and budget > 0:
		budget -= 1
		var raw: String = queue.pop_front()
		var line := raw.strip_edges()
		if line.begins_with("=> "):
			jump(line.substr(3))
		elif line.begins_with("set "):
			var parts := line.substr(4).split(" ")
			var key: String = parts[0]
			var value: Variant = true if parts[2] == "true" else int(parts[2])
			match parts[1]:
				"+=": state[key] = state.get(key, 0) + value
				"-=": state[key] = state.get(key, 0) - value
				"=": state[key] = value
		elif line.begins_with("do Game.learn_martial("):
			state["ma_sang_zi_quan_layer"] = 1
		elif line.begins_with("if "):
			if line != 'if player_gender == "female":':
				error = "不支援的條件：" + line
				return {"end": true}
			var yes := take_body(indent(raw))
			var no: Array = []
			if not queue.is_empty() and String(queue[0]).strip_edges() == "else:":
				queue.pop_front()
				no = take_body(indent(raw))
			queue = (yes if state.player_gender == "female" else no) + queue
		elif line.begins_with("- "):
			var choices: Array = []
			while true:
				choices.append({"text": line.substr(2), "body": take_body(indent(raw))})
				if queue.is_empty() or not String(queue[0]).begins_with("- "):
					break
				raw = queue.pop_front()
				line = raw.strip_edges()
			return {"choices": choices}
		elif ": " in line:
			var split_at := line.find(": ")
			var content := line.substr(split_at + 2)
			var regex := RegEx.new()
			regex.compile("\\[[^\\]]*\\]")
			content = regex.sub(content, "", true)
			content = content.replace("{{player_given}}", state.player_given)
			content = content.replace("{{p_sibling}}", "姊姊" if state.player_gender == "female" else "哥哥")
			return {"speaker": line.substr(0, split_at), "text": content}
		else:
			error = "不支援的語法：" + line
			queue.clear()
			return {"end": true}
	if budget <= 0:
		error = "對話跳轉超過安全上限"
	return {"end": true}

func choose(choice: Dictionary) -> void:
	queue = choice.body.duplicate() + queue
