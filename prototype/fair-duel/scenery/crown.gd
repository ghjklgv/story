extends MultiMeshInstance3D

func _ready() -> void:
	var sway := create_tween().set_loops().set_trans(Tween.TRANS_SINE)
	var seconds := 2.7 + .3*sin(global_position.x)
	sway.tween_property(self,"rotation:z",.012,seconds)
	sway.tween_property(self,"rotation:z",-.012,seconds)
