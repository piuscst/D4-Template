class_name GhostPowerup
extends "res://core/powerup.gd"


func _init() -> void:
	kind = "ghost"
	duration = 10.0


func passes_through_body() -> bool:
	return true
