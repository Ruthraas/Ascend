extends VBoxContainer

signal preview_started

const Loader = preload("res://audio/local_track_loader.gd")

var _worker: Thread
var _pending_path: String

@onready var pick: Button = $Pick
@onready var toggle: Button = $Preview
@onready var status: Label = $Status
@onready var player: AudioStreamPlayer = $Player
@onready var chooser: FileDialog = $Chooser


func _ready() -> void:
	set_process(false)
	pick.pressed.connect(func() -> void: chooser.popup_centered_ratio(0.75))
	chooser.file_selected.connect(open_track)
	toggle.pressed.connect(_toggle)
	player.finished.connect(stop_preview)
	visibility_changed.connect(func() -> void:
		if not is_visible_in_tree():
			stop_preview())


func open_track(path: String) -> void:
	if _worker != null:
		return
	stop_preview()
	_pending_path = path
	_worker = Thread.new()
	if _worker.start(Loader.load_audio.bind(path)) != OK:
		_worker = null
		status.text = "RHYTHM_AUDIO_UNREADABLE"
		return
	status.text = "RHYTHM_AUDIO_LOADING"
	pick.disabled = true
	toggle.disabled = true
	set_process(true)


func _process(_delta: float) -> void:
	if _worker.is_alive():
		return
	var result: Dictionary = _worker.wait_to_finish()
	_worker = null
	set_process(false)
	pick.disabled = false
	if result.status.is_empty():
		player.stream = result.stream
		status.text = _pending_path.get_file()
	else:
		status.text = result.status
	toggle.disabled = player.stream == null


func _exit_tree() -> void:
	if _worker != null:
		_worker.wait_to_finish()


func stop_preview() -> void:
	player.stop()
	toggle.text = "RHYTHM_AUDIO_PREVIEW"


func _toggle() -> void:
	if player.playing:
		stop_preview()
	elif player.stream != null:
		preview_started.emit()
		player.play()
		toggle.text = "RHYTHM_AUDIO_STOP"
