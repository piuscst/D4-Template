## One run at the game: the board and the dragon on it, from the first tick until the
## run ends. Rules that involve more than the dragon (food, score, what the dragon can
## run into) belong here, so Dragon stays about movement and app/ only draws.
class_name Session
extends RefCounted

signal passenger_collected
signal powerup_collected(kind: String)
signal powerup_expired(kind: String)
signal train_crashed
signal train_started

const Registry := preload("res://core/powerup_registry.gd")

const NO_PASSENGER := Vector2i(-1, -1)
const POWERUP_EVERY := 3

var board: Board
var dragon: Dragon
var passenger_cell := NO_PASSENGER
var powerup_cell := NO_PASSENGER
var powerup_kind := ""
var active: Array = []
var score := 0
var delivered := 0
var started := false
var crashed := false
var _rng := RandomNumberGenerator.new()


func _init(grid_size: Vector2i, passenger_seed := 1, level: Level = null) -> void:
	board = Board.bordered(grid_size) if level == null else level.board
	dragon = Dragon.new(board.size)
	if level != null:
		var offset := level.start - dragon.body[0]
		for i in dragon.body.size():
			dragon.body[i] += offset
	_rng.seed = passenger_seed
	_place_passenger()


func turn(direction: Vector2i) -> void:
	if crashed:
		return
	if not started:
		train_started.emit()
	started = true
	dragon.turn(direction)


func tick_scale() -> float:
	var scale := 1.0
	for entry in active:
		scale *= entry.powerup.tick_scale()
	return scale


func grant(kind: String) -> void:
	active = active.filter(func(entry): return entry.powerup.kind != kind)
	var powerup = Registry.make(kind)
	active.append({"powerup": powerup, "time": powerup.duration})
	powerup_collected.emit(kind)


func advance(delta: float) -> void:
	if not started or crashed:
		return
	for entry in active.duplicate():
		entry.time -= delta
		if entry.time <= 0.0:
			active.erase(entry)
			powerup_expired.emit(entry.powerup.kind)


func tick() -> void:
	if not started or crashed:
		return

	var head := dragon.next_head()
	var old_tail: Vector2i = dragon.body.back()
	var collecting := head == passenger_cell
	var ghost := active.any(func(entry): return entry.powerup.passes_through_body())
	var hits_body := dragon.body.has(head) and (head != old_tail or collecting) and not ghost
	if board.is_solid(head) or hits_body:
		crashed = true
		train_crashed.emit()
		return

	dragon.tick()
	if collecting:
		dragon.body.append(old_tail)
		score += _scored(1)
		delivered += 1
		passenger_collected.emit()
		_place_passenger()
		if delivered % POWERUP_EVERY == 0 and powerup_kind == "":
			_place_powerup()
	if head == powerup_cell:
		var kind := powerup_kind
		powerup_cell = NO_PASSENGER
		powerup_kind = ""
		grant(kind)


func _scored(points: int) -> int:
	for entry in active:
		points = entry.powerup.score_for(points)
	return points


func _age_powerups() -> void:
	for entry in active.duplicate():
		entry.ticks -= 1
		if entry.ticks <= 0:
			active.erase(entry)
			powerup_expired.emit(entry.powerup.kind)


func _place_powerup() -> void:
	powerup_cell = _random_free_cell()
	if powerup_cell == NO_PASSENGER:
		return
	var kinds := Registry.kinds()
	powerup_kind = kinds[_rng.randi_range(0, kinds.size() - 1)]
	print("powerup spawned: ", powerup_kind, " at ", powerup_cell)


func _place_passenger() -> void:
	passenger_cell = _random_free_cell()


func _random_free_cell() -> Vector2i:
	var free_cells: Array[Vector2i] = []
	for x in board.size.x:
		for y in board.size.y:
			var cell := Vector2i(x, y)
			if board.is_solid(cell) or dragon.body.has(cell):
				continue
			if cell == passenger_cell or cell == powerup_cell:
				continue
			free_cells.append(cell)
	if free_cells.is_empty():
		return NO_PASSENGER
	return free_cells[_rng.randi_range(0, free_cells.size() - 1)]
