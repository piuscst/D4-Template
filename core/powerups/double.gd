class_name DoublePowerup
extends "res://core/powerup.gd"


func _init() -> void:
	kind = "double"
	duration = 15.0


func score_for(points: int) -> int:
	return points * 2
