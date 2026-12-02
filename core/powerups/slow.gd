class_name SlowPowerup
extends "res://core/powerup.gd"


func _init() -> void:
	kind = "slow"
	duration = 8.0


func tick_scale() -> float:
	return 2.0
