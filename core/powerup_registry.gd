class_name PowerupRegistry
extends RefCounted

const Base := preload("res://core/powerup.gd")

const ALL := {
	"ghost": preload("res://core/powerups/ghost.gd"),
	"double": preload("res://core/powerups/double.gd"),
	"slow": preload("res://core/powerups/slow.gd"),
}


static func kinds() -> Array:
	return ALL.keys()


static func make(kind: String) -> Base:
	return ALL[kind].new()
