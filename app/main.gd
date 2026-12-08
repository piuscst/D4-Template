## Engine adapter: keeps the clock, passes keys to the Session, and draws what it holds.
## It never decides rules: those live in core/session.gd.
extends Node3D

const GRID := Vector2i(24, 24)  # your call: bigger grids make the dragon feel finer
const TICK_SECONDS := 0.1
const CAMERA_OFFSET := Vector3(0, 11, 7.5)  # above and behind the head
const DIRECTIONS := {
	"ui_up": Vector2i.UP,
	"ui_down": Vector2i.DOWN,
	"ui_left": Vector2i.LEFT,
	"ui_right": Vector2i.RIGHT,
}
const MUSIC := "res://sfx/music.wav"
const SOUNDS := {
	"start": "res://sfx/start.wav",
	"passenger": "res://sfx/passenger.wav",
	"powerup": "res://sfx/powerup.wav",
	"expire": "res://sfx/expire.wav",
	"crash": "res://sfx/crash.wav",
	"double": "res://sfx/DOUBLEPOINTS.mp3"
}
const POWERUP_SOUNDS := {"double": "double", "ghost": "powerup", "slow": "powerup"}

var session := Session.new(GRID)
var meshes := {}  # kit piece name -> Mesh, shared by everything that shows it (Flyweight)
var segments: Array[MeshInstance3D] = []
var camera := Camera3D.new()
var passenger := MeshInstance3D.new()
var powerup_pickup := MeshInstance3D.new()
var score_label := Label.new()
var yard_picker := OptionButton.new()
var _levels: Array[Level] = []
var _yard_index := 0
var _stage: Stage
var _players := {}
var _music := AudioStreamPlayer.new()
var _clock := 0.0


func _ready() -> void:
	for path in Level.paths():
		var level := Level.load_file(path)
		if level.error.is_empty():
			_levels.append(level)
		else:
			push_warning(level.error)
	session = _new_session()
	meshes = Stage.load_kit()
	add_child(camera)
	_build_stage()
	passenger.mesh = meshes["passenger"]
	add_child(passenger)
	add_child(powerup_pickup)
	_load_sounds()
	_bind_sounds()
	_load_music()
	var hud := CanvasLayer.new()
	add_child(hud)
	hud.add_child(yard_picker)
	yard_picker.position = Vector2(16, 12)
	yard_picker.custom_minimum_size = Vector2(250, 36)
	yard_picker.focus_mode = Control.FOCUS_NONE
	for level in _levels:
		yard_picker.add_item(level.title)
	yard_picker.visible = not _levels.is_empty()
	yard_picker.item_selected.connect(_select_yard)
	hud.add_child(score_label)
	score_label.position = Vector2(16, 60)
	score_label.add_theme_font_size_override("font_size", 24)
	score_label.add_theme_color_override("font_outline_color", Color.BLACK)
	score_label.add_theme_constant_override("outline_size", 5)
	_draw_session()


## Input arrives as events, so even a tap shorter than one frame is never missed.
func _unhandled_input(event: InputEvent) -> void:
	if session.crashed and event.is_action_pressed("ui_accept"):
		_restart()
		return
	for action in DIRECTIONS:
		if event.is_action_pressed(action):
			session.turn(DIRECTIONS[action])
			_start_music()
			return


func _process(delta: float) -> void:
	if session.started and not session.crashed:
		session.advance(delta)
		_clock += delta
		while _clock >= TICK_SECONDS * session.tick_scale() and not session.crashed:
			_clock -= TICK_SECONDS * session.tick_scale()
			session.tick()
		_draw_session()
	var target_pitch := 1.0 / session.tick_scale()
	_music.pitch_scale = lerpf(_music.pitch_scale, target_pitch, 1 - exp(-6 * delta))
	_follow(delta)


func _restart() -> void:
	session = _new_session()
	_bind_sounds()
	_music.stop()
	_music.pitch_scale = 1.0
	for player in _players.values():
		player.stop()
	_clock = 0.0
	_build_stage()
	_draw_session()


func _new_session() -> Session:
	if _levels.is_empty():
		return Session.new(GRID)
	var level := _levels[_yard_index]
	return Session.new(level.board.size, 1, level)


func _select_yard(index: int) -> void:
	_yard_index = index
	_restart()


## Sky, light, and tiles live in app/stage.gd; the camera follows the head.
func _build_stage() -> void:
	if is_instance_valid(_stage):
		_stage.free()
	_stage = Stage.new(session.board.tiles, meshes)
	add_child(_stage)
	camera.position = _center(session.dragon.body[0]) + CAMERA_OFFSET


## Ease toward the head each frame, so the camera glides while the dragon steps.
func _follow(delta: float) -> void:
	var target := _center(session.dragon.body[0]) + CAMERA_OFFSET
	camera.position = camera.position.lerp(target, 1 - exp(-3 * delta))
	camera.look_at(camera.position - CAMERA_OFFSET)


func _draw_session() -> void:
	passenger.visible = session.passenger_cell != Session.NO_PASSENGER
	if passenger.visible:
		passenger.position = _center(session.passenger_cell)
	powerup_pickup.visible = session.powerup_kind != "" and session.powerup_kind in meshes
	if powerup_pickup.visible:
		powerup_pickup.mesh = meshes[session.powerup_kind]
		powerup_pickup.position = _center(session.powerup_cell)
	score_label.text = "Score: %d\nPassengers: %d" % [session.score, session.delivered]
	for entry in session.active:
		score_label.text += "\n%s: %.1fs" % [entry.powerup.kind, entry.time]
	if session.crashed:
		score_label.text += "\nTrain stopped! Press Enter to restart."
	elif not session.started:
		score_label.text += "\nPress an arrow key to start."
	_draw_dragon()


func _draw_dragon() -> void:
	var body := session.dragon.body
	while segments.size() < body.size():
		var segment := MeshInstance3D.new()
		add_child(segment)
		segments.append(segment)
	var placed := Kit.layout(body)
	for i in segments.size():
		var segment := segments[i]
		segment.visible = i < body.size()
		if not segment.visible:
			continue
		var cell := body[i]
		segment.mesh = meshes[Kit.Piece.keys()[placed[i][0]].to_lower()]
		segment.position = _center(cell)
		segment.rotation.y = placed[i][1] * PI / 2


func _load_sounds() -> void:
	for sound_name in SOUNDS:
		if not ResourceLoader.exists(SOUNDS[sound_name]):
			push_warning("Missing %s; run deno task sfx and deno task import" % SOUNDS[sound_name])
			continue
		var player := AudioStreamPlayer.new()
		player.stream = load(SOUNDS[sound_name])
		add_child(player)
		_players[sound_name] = player


func _bind_sounds() -> void:
	session.train_started.connect(func(): _play("start"))
	session.passenger_collected.connect(func(): _play("passenger"))
	session.powerup_collected.connect(func(kind): _play(POWERUP_SOUNDS.get(kind, "powerup")))
	session.powerup_expired.connect(func(_kind): _play("expire"))
	session.train_crashed.connect(func(): _play("crash"))
	session.train_crashed.connect(func(): _music.stop())


func _play(sound_name: String) -> void:
	if sound_name in _players:
		_players[sound_name].play()


func _load_music() -> void:
	if not ResourceLoader.exists(MUSIC):
		push_warning("Missing %s; run deno task sfx and deno task import" % MUSIC)
		return
	_music.stream = load(MUSIC)
	_music.volume_db = 1.0  # keep it under the effects
	_music.finished.connect(_music.play)  # loop
	add_child(_music)


func _start_music() -> void:
	if _music.stream and not _music.playing:
		_music.play()


func _center(cell: Vector2i) -> Vector3:
	return Vector3(cell.x + 0.5, 0, cell.y + 0.5)
