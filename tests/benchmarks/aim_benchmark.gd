extends Node

const MENU: PackedScene = preload("res://app/main.tscn")
const ARENA: PackedScene = preload("res://training/aim/arena/arena_preview.tscn")
const Emitter = preload("res://training/aim/player/shot_emitter.gd")
const WARMUP_USEC: int = 1_000_000
const SAMPLE_USEC: int = 4_000_000
const RESTART_COUNT: int = 30

var _scenario: String
var _output_dir: String
var _arena: Node
var _first_frame_usec: int = 0
var _sample_start_usec: int = 0
var _previous_frame_usec: int = 0
var _next_shot_usec: int = 0
var _physics_ticks: int = 0
var _restarts: int = 0
var _done: bool = false
var _frames_usec: Array[float] = []
var _latency_usec: Array[float] = []
var _requested_usec: Dictionary[int, int] = {}
var _press := InputEventAction.new()
var _release := InputEventAction.new()


func _ready() -> void:
	var arguments := OS.get_cmdline_user_args()
	if arguments.size() != 2 or arguments[0] not in ["menu", "arena", "restarts"]:
		push_error("Expected a benchmark scenario and an output directory.")
		get_tree().quit(1)
		return
	_scenario = arguments[0]
	_output_dir = arguments[1]
	_press.action = &"fire"
	_press.pressed = true
	_release.action = &"fire"

	if _scenario == "menu":
		add_child(MENU.instantiate())
	else:
		_arena = ARENA.instantiate()
		add_child(_arena)
		if get_window().focus_exited.is_connected(_arena.pause_session):
			get_window().focus_exited.disconnect(_arena.pause_session)
		_arena.player.set_physics_process(false)
		_arena.shooter.shot_requested.connect(_on_shot_requested)
		_arena.shooter.shot_resolved.connect(_on_shot_resolved)

	get_window().size = Vector2i(1920, 1080)
	get_window().position = Vector2i(-30000, -30000)
	Engine.max_fps = 0
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	RenderingServer.frame_post_draw.connect(_on_frame)


func _on_frame() -> void:
	if _done:
		return
	var now := Time.get_ticks_usec()
	if _first_frame_usec == 0:
		_first_frame_usec = now
		_write("ready", "1")
		return
	if now - _first_frame_usec < WARMUP_USEC:
		return
	if _sample_start_usec == 0:
		_sample_start_usec = now
		_next_shot_usec = now
		_write("sample", "1")
	elif _previous_frame_usec != 0:
		_frames_usec.append(float(now - _previous_frame_usec))
	_previous_frame_usec = now

	if _scenario == "arena" and now >= _next_shot_usec:
		_arena.shooter.process_trigger(_press)
		_arena.shooter.process_trigger(_release)
		_next_shot_usec = now + 200_000
	if now - _sample_start_usec >= SAMPLE_USEC:
		_finish(now)


func _physics_process(delta: float) -> void:
	if _arena == null or _sample_start_usec == 0 or _done:
		return
	_physics_ticks += 1
	if _scenario == "arena":
		var strafe := 1.0 if int(floor(_physics_ticks / 30.0)) % 2 == 0 else -1.0
		_arena.player.step_movement(Vector2(strafe, 0), false, delta)
	elif _scenario == "restarts" and Time.get_ticks_usec() - _sample_start_usec >= 500_000:
		if _restarts < RESTART_COUNT and _physics_ticks % 3 == 0:
			_arena.restart_session()
			_restarts += 1
			if _restarts == RESTART_COUNT:
				_write("restarts_done", "1")


func _on_shot_requested(request: Emitter.ShotRequest) -> void:
	_requested_usec[request.get_instance_id()] = Time.get_ticks_usec()


func _on_shot_resolved(result: Emitter.ShotResult) -> void:
	var id := result.request.get_instance_id()
	if _requested_usec.has(id):
		_latency_usec.append(float(Time.get_ticks_usec() - int(_requested_usec[id])))
		_requested_usec.erase(id)


func _finish(now: int) -> void:
	_done = true
	var duration := now - _sample_start_usec
	var result := {
		"scenario": _scenario,
		"resolution": [get_window().size.x, get_window().size.y],
		"renderer": RenderingServer.get_current_rendering_method(),
		"vsync_mode": DisplayServer.window_get_vsync_mode(),
		"physics_hz": Engine.physics_ticks_per_second,
		"fps": 1_000_000.0 * _frames_usec.size() / duration,
		"frame_p95_ms": _p95(_frames_usec) / 1000.0,
		"shot_p95_ms": _p95(_latency_usec) / 1000.0 if not _latency_usec.is_empty() else null,
		"shot_samples": _latency_usec.size(),
		"restarts": _restarts,
	}
	var ok := _frames_usec.size() > 1 and (_scenario != "arena" or not _latency_usec.is_empty())
	ok = ok and (_scenario != "restarts" or _restarts == RESTART_COUNT)
	_write("result.json", JSON.stringify(result, "  "))
	get_tree().quit(0 if ok else 1)


func _p95(values: Array[float]) -> float:
	if values.is_empty():
		return 0.0
	values.sort()
	return values[ceili(values.size() * 0.95) - 1]


func _write(name: String, content: String) -> void:
	var file := FileAccess.open(_output_dir.path_join(name), FileAccess.WRITE)
	if file == null:
		push_error("Cannot write benchmark output.")
		get_tree().quit(1)
		return
	file.store_string(content)
	file.close()
