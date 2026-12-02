extends RefCounted

const Registry := preload("res://core/powerup_registry.gd")
const SessionScript := preload("res://core/session.gd")
const GRID := Vector2i(48, 48)

var failures: Array[String] = []


func check(condition: bool, label: String) -> void:
	if not condition:
		failures.append(label)


func _session():
	var s = SessionScript.new(GRID)
	s.passenger_cell = Vector2i(-1, -1)  # keep random food out of the way
	s.started = true
	return s


func _loop_body() -> Array[Vector2i]:
	return [Vector2i(5, 5), Vector2i(6, 5), Vector2i(6, 6), Vector2i(5, 6), Vector2i(4, 6)]


func test_every_registered_powerup_fits_the_interface() -> void:
	for kind in Registry.kinds():
		var p = Registry.make(kind)
		check(p.kind == kind, "%s: kind matches registry name" % kind)
		check(p.duration > 0.0, "%s: has a duration" % kind)
		check(p.tick_scale() > 0.0, "%s: tick_scale is positive" % kind)


func test_ghost_survives_its_own_body() -> void:
	var s = _session()
	s.dragon.body = _loop_body()
	s.grant("ghost")
	s.tick()
	check(not s.crashed, "ghost: no crash into own body")


func test_without_ghost_the_body_still_crashes() -> void:
	var s = _session()
	s.dragon.body = _loop_body()
	s.tick()
	check(s.crashed, "control: crashes without the powerup")


func test_double_doubles_the_score() -> void:
	var s = _session()
	s.grant("double")
	s.passenger_cell = s.dragon.next_head()
	s.tick()
	check(s.score == 2, "double: one passenger scores 2")


func test_slow_stretches_ticks_then_expires() -> void:
	var s = _session()
	s.grant("slow")
	check(s.tick_scale() == 2.0, "slow: tick_scale is 2")
	s.advance(s.active[0].powerup.duration - 0.1)
	check(s.tick_scale() == 2.0, "slow: still active just before its duration ends")
	s.advance(0.2)
	check(s.tick_scale() == 1.0, "slow: back to normal after its duration")
	check(s.active.is_empty(), "slow: removed from active")
