class_name Level
extends RefCounted

const LEGEND := {"#": "wall", ".": "floor", "S": "floor"}
const TRAIN_LENGTH := 4

var board: Board
var start := Vector2i(-1, -1)
var title := ""
var error := ""


static func paths() -> Array[String]:
	var result: Array[String] = []
	for file in DirAccess.get_files_at("res://levels"):
		if file.ends_with(".txt"):
			result.append("res://levels/" + file)
	result.sort()
	return result


static func load_file(path: String) -> Level:
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		var missing := Level.new()
		missing.error = "Could not read %s" % path
		return missing
	return parse(file.get_as_text(), path)


static func parse(text: String, source := "map") -> Level:
	var level := Level.new()
	level.title = source.get_file().get_basename().replace("_", " ").capitalize()
	var rows := text.replace("\r\n", "\n").trim_suffix("\n").split("\n")
	if rows[0].is_empty():
		level.error = "%s: map is empty" % source
		return level
	level.board = Board.new()
	level.board.size = Vector2i(rows[0].length(), rows.size())
	var starts := 0
	for y in rows.size():
		if rows[y].length() != level.board.size.x:
			level.error = "%s:%d: rows must have the same width" % [source, y + 1]
			return level
		for x in rows[y].length():
			var symbol := rows[y][x]
			if not symbol in LEGEND:
				level.error = "%s:%d: unknown tile '%s'" % [source, y + 1, symbol]
				return level
			var cell := Vector2i(x, y)
			level.board.tiles[cell] = LEGEND[symbol]
			if symbol == "S":
				level.start = cell
				starts += 1
	if starts != 1:
		level.error = "%s: expected one S, found %d" % [source, starts]
		return level
	# The train starts facing right, with three carriages behind the engine.
	for offset in range(-TRAIN_LENGTH + 1, 2):
		if level.board.is_solid(level.start + Vector2i(offset, 0)):
			level.error = "%s: train needs four clear cells and room for its first step" % source
			return level
	return level
