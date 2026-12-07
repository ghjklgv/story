extends Node2D

const Appearance = preload("res://appearance.gd")
var look := Appearance.defaults()
var traits: Dictionary = {}
var gender := "male"
var age := 8
var facing := 0
var stride := 0.0

func _draw() -> void:
	Appearance.paint(self, look, Vector2(40, 93), 0.42 if age >= 18 else 0.52, facing, stride, traits, gender, age)
