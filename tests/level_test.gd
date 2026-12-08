extends "res://tests/test_case.gd"

const MAP := "############\n#..........#\n#....S.....#\n#..........#\n############\n"


func test_every_yard_loads_and_has_a_clear_train_start() -> void:
	var paths := Level.paths()
	assert_true(paths.size() >= 3)
	for path in paths:
		var level := Level.load_file(path)
		assert_eq(level.error, "")
		if not level.error.is_empty():
			continue
		var session := Session.new(level.board.size, 1, level)
		assert_eq(session.dragon.body[0], level.start)
		for cell in session.dragon.body:
			assert_true(not session.board.is_solid(cell))
		assert_true(not session.board.is_solid(session.passenger_cell))
		assert_true(not session.dragon.body.has(session.passenger_cell))
		session.turn(Vector2i.RIGHT)
		session.tick()
		assert_true(not session.crashed)
		assert_eq(session.dragon.body[0], level.start + Vector2i.RIGHT)


func test_every_floor_cell_is_reachable_in_each_yard() -> void:
	for path in Level.paths():
		var level := Level.load_file(path)
		assert_eq(level.error, "")
		if not level.error.is_empty():
			continue
		var reached := {level.start: true}
		var pending: Array[Vector2i] = [level.start]
		while not pending.is_empty():
			var cell: Vector2i = pending.pop_front()
			for direction in [Vector2i.UP, Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT]:
				var next: Vector2i = cell + direction
				if not level.board.is_solid(next) and not next in reached:
					reached[next] = true
					pending.append(next)
		for cell in level.board.tiles:
			if not level.board.is_solid(cell):
				assert_true(cell in reached)


func test_legend_matches_the_board() -> void:
	var level := Level.parse(MAP)
	assert_eq(level.error, "")
	assert_eq(level.board.size, Vector2i(12, 5))
	assert_eq(level.start, Vector2i(5, 2))
	assert_eq(level.board.kind_at(Vector2i(0, 0)), "wall")
	assert_eq(level.board.kind_at(level.start), "floor")
	assert_eq(level.board.kind_at(Vector2i(1, 1)), "floor")
	assert_true(level.board.is_solid(Vector2i(-1, 2)))


func test_windows_line_endings_and_no_final_newline() -> void:
	assert_eq(Level.parse(MAP.replace("\n", "\r\n")).error, "")
	assert_eq(Level.parse(MAP.trim_suffix("\n")).error, "")


func test_bad_maps_report_the_file_and_problem() -> void:
	assert_true(Level.parse("", "empty.txt").error.begins_with("empty.txt:"))
	var uneven := Level.parse(MAP.replace("#..........#", "#..#"), "uneven.txt")
	assert_true(uneven.error.begins_with("uneven.txt:2:"))
	var unknown := Level.parse(MAP.replace("S", "?"), "unknown.txt")
	assert_true(unknown.error.begins_with("unknown.txt:3:"))
	assert_true(not Level.parse(MAP.replace("S", ".")).error.is_empty())
	assert_true(not Level.parse(MAP.replace("#..........#", "#S.........#")).error.is_empty())
	assert_true(not Level.parse(MAP.replace("#....S", "#...#S")).error.is_empty())
	assert_true(not Level.parse(MAP.replace("S.....", "S#....")).error.is_empty())
	assert_true(not Level.load_file("res://levels/missing.txt").error.is_empty())


func test_loaded_walls_stop_the_train() -> void:
	var level := Level.parse(MAP.replace("S.....", "S..#.."))
	assert_eq(level.error, "")
	var session := Session.new(level.board.size, 1, level)
	session.passenger_cell = Session.NO_PASSENGER
	session.turn(Vector2i.RIGHT)
	for i in 3:
		session.tick()
	assert_true(session.crashed)
	assert_eq(session.dragon.body[0], Vector2i(7, 2))


func test_loading_a_new_session_resets_the_run() -> void:
	var level := Level.parse(MAP)
	var first := Session.new(level.board.size, 1, level)
	first.passenger_cell = first.dragon.next_head()
	first.turn(Vector2i.RIGHT)
	first.tick()
	first.grant("slow")
	var restarted := Session.new(level.board.size, 1, level)
	assert_eq(first.score, 1)
	assert_eq(restarted.score, 0)
	assert_eq(restarted.delivered, 0)
	assert_eq(restarted.dragon.body.size(), 4)
	assert_eq(restarted.dragon.body[0], level.start)
	assert_true(restarted.active.is_empty())
	assert_true(not restarted.started)
	assert_true(not restarted.crashed)
