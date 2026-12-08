extends Node
## 本機玩家與偏好；不連接網路或收集密碼。
var player_name := ""
var last_name := ""
var launch_request := ""
var flash := ""
var profile_path := "user://player_profile.json"
var save_override := ""
var sound_volume := 0.5
var fullscreen := false
var music: AudioStreamPlayer

func _ready() -> void:
	var value: Variant = JSON.parse_string(FileAccess.get_file_as_string(profile_path)) if FileAccess.file_exists(profile_path) else null
	if value is Dictionary:
		if valid_name(value.get("last_name")): last_name = value.last_name
		var volume: Variant = value.get("sound_volume")
		if (volume is int or volume is float) and is_finite(float(volume)): sound_volume = clampf(volume, 0, 1)
		if value.get("fullscreen") is bool: fullscreen = value.fullscreen
	apply_display()
	if DisplayServer.get_name() != "headless": start_music()

func valid_name(value: Variant) -> bool:
	if not value is String or value != value.strip_edges() or value.length() < 1 or value.length() > 12: return false
	for i in range(value.length()):
		if value.unicode_at(i) < 32 or value.unicode_at(i) == 127: return false
	return true

func active_save_path() -> String:
	if not save_override.is_empty(): return save_override
	return "user://huaixia_scene_v1.json" if player_name.is_empty() else "user://journey_" + player_name.sha256_text().substr(0, 24) + ".json"

func store_preferences() -> bool:
	var file := FileAccess.open(profile_path + ".tmp", FileAccess.WRITE)
	if file == null: return false
	file.store_string(JSON.stringify({"last_name": last_name, "sound_volume": sound_volume, "fullscreen": fullscreen}))
	file.close()
	return DirAccess.rename_absolute(profile_path + ".tmp", profile_path) == OK

func login(value: String) -> bool:
	value = value.strip_edges()
	if not valid_name(value): return false
	var old_name := last_name
	last_name = value
	if not store_preferences():
		last_name = old_name
		return false
	player_name = value
	return true

func logout() -> void:
	player_name = ""
	launch_request = ""

func release_audio() -> void:
	for child in get_children():
		if child is AudioStreamPlayer:
			child.stop()
			child.stream = null

func _exit_tree() -> void:
	release_audio()

func apply_display() -> void:
	if DisplayServer.get_name() != "headless":
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN if fullscreen else DisplayServer.WINDOW_MODE_WINDOWED)

func update_volume(value: float) -> void:
	sound_volume = clampf(value, 0, 1)
	if is_instance_valid(music): music.volume_db = linear_to_db(maxf(0.0001, sound_volume)) - 17

func tone(frequency := 660.0) -> void:
	if sound_volume <= 0 or DisplayServer.get_name() == "headless": return
	var samples := PackedByteArray()
	samples.resize(4410 * 2)
	for i in range(4410):
		var t := float(i) / 22050.0
		var envelope := sin(minf(1, t * 100) * PI / 2) * exp(-t * 22)
		samples.encode_s16(i * 2, int(sin(TAU * frequency * t) * envelope * 12000))
	var stream := AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = 22050
	stream.data = samples
	var effect := AudioStreamPlayer.new()
	effect.stream = stream
	effect.volume_db = linear_to_db(maxf(0.0001, sound_volume)) - 10
	add_child(effect)
	effect.finished.connect(effect.queue_free)
	effect.play()

func start_music() -> void:
	# 原創五聲音階撥弦，無外部音樂素材。
	var samples := PackedByteArray()
	samples.resize(176400 * 2)
	var notes := [261.63, 329.63, 392.0, 523.25, 440.0, 392.0, 329.63, 293.66]
	for i in range(176400):
		var t := float(i) / 22050.0
		var local := fmod(t, 1.0)
		var frequency: float = notes[int(t)]
		var wave := sin(TAU * frequency * local) + 0.3 * sin(TAU * frequency * 2.0 * local)
		var envelope := minf(1, local * 180) * exp(-local * 5)
		samples.encode_s16(i * 2, int(wave * envelope * 9000))
	var stream := AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = 22050
	stream.data = samples
	stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
	stream.loop_end = 176400
	music = AudioStreamPlayer.new()
	music.stream = stream
	add_child(music)
	update_volume(sound_volume)
	music.play()

func settings_controls(parent: VBoxContainer, back: Callable) -> void:
	var label := Label.new()
	label.text = "音樂與音效音量"
	parent.add_child(label)
	var volume := HSlider.new()
	volume.name = "Volume"
	volume.min_value = 0
	volume.max_value = 1
	volume.step = 0.05
	volume.value = sound_volume
	volume.custom_minimum_size.y = 36
	volume.value_changed.connect(update_volume)
	parent.add_child(volume)
	var display := CheckButton.new()
	display.name = "Fullscreen"
	display.text = "全螢幕顯示"
	display.button_pressed = fullscreen
	display.toggled.connect(func(value: bool):
		fullscreen = value
		apply_display())
	parent.add_child(display)
	var note := Label.new()
	note.text = "設定會保存在這台電腦。"
	parent.add_child(note)
	var done := Button.new()
	done.text = "儲存設定並返回"
	done.custom_minimum_size.y = 46
	done.pressed.connect(func():
		if store_preferences():
			tone()
			back.call()
		else: note.text = "設定未能寫入，請檢查儲存空間。")
	parent.add_child(done)
