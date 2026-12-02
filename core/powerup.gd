## One timed rule tweak (Strategy). Session asks every active powerup the same
class_name Powerup
extends RefCounted

var kind := ""  # also its piece name in tools/build_art.py's PICKUPS
var duration := 0.0  # ticks


func passes_through_body() -> bool:
	return false


func score_for(points: int) -> int:
	return points


## Multiplies the tick interval: above 1 is slower.
func tick_scale() -> float:
	return 1.0
