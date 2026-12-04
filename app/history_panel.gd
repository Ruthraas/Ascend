extends VBoxContainer

const History = preload("res://storage/session_history.gd")
const Records = preload("res://analytics/session_records.gd")
const PAGE_SIZE: int = 20
const EXERCISES := {"basic": "CLASSIC_BASIC", "gridshot": "CLASSIC_GRIDSHOT", "microshot": "CLASSIC_MICROSHOT", "tracking": "CLASSIC_TRACKING"}
const DIFFICULTIES := {"easy": "CLASSIC_EASY", "normal": "CLASSIC_NORMAL", "hard": "CLASSIC_HARD"}

var _sessions: Array[Dictionary] = []
var _matches: Array[Dictionary] = []
var _best_ids: Dictionary = {}
var _shown: int = 0

@onready var exercise: OptionButton = $Exercise
@onready var difficulty: OptionButton = $Difficulty
@onready var bests_only: CheckButton = $BestsOnly
@onready var empty: Label = $Empty
@onready var rows: VBoxContainer = $Rows
@onready var more: Button = $More


func _ready() -> void:
	_setup_filter(exercise, "HISTORY_ALL_EXERCISES", EXERCISES)
	_setup_filter(difficulty, "HISTORY_ALL_DIFFICULTIES", DIFFICULTIES)
	exercise.item_selected.connect(func(_index: int) -> void: _render())
	difficulty.item_selected.connect(func(_index: int) -> void: _render())
	bests_only.toggled.connect(func(_enabled: bool) -> void: _render())
	more.pressed.connect(_show_more)


func show_history(directory: String) -> void:
	_sessions = History.new(directory.path_join("session_history")).load_sessions()
	_best_ids = Records.personal_best_ids(_sessions)
	_render()


func refresh_language() -> void:
	if visible:
		_render()


func _setup_filter(option: OptionButton, all_key: String, choices: Dictionary) -> void:
	option.add_item(all_key)
	option.set_item_metadata(0, "")
	for key: String in choices:
		option.add_item(choices[key])
		option.set_item_metadata(option.item_count - 1, key)


func _render() -> void:
	for row: Node in rows.get_children():
		rows.remove_child(row)
		row.queue_free()
	_matches = Records.filter_sessions(_sessions, exercise.get_selected_metadata(), difficulty.get_selected_metadata())
	if bests_only.button_pressed:
		_matches = _matches.filter(func(record: Dictionary) -> bool: return _best_ids.has(record.id))
	empty.visible = _matches.is_empty()
	empty.text = "HISTORY_EMPTY" if _sessions.is_empty() else "HISTORY_NO_MATCHES"
	_shown = 0
	_show_more()


func _show_more() -> void:
	var end := mini(_shown + PAGE_SIZE, _matches.size())
	for index: int in range(_shown, end):
		_add_row(_matches[index])
	_shown = end
	more.visible = _shown < _matches.size()


func _add_row(record: Dictionary) -> void:
	var card := PanelContainer.new()
	card.theme_type_variation = &"CardPanel"
	rows.add_child(card)
	var details := VBoxContainer.new()
	card.add_child(details)
	var exercise_name := tr(EXERCISES.get(record.exercise, record.exercise))
	var difficulty_name := tr(DIFFICULTIES.get(record.difficulty, record.difficulty))
	var title := "%s · %s" % [exercise_name, difficulty_name]
	if _best_ids.has(record.id):
		title += " · " + tr(&"HISTORY_BEST")
	_add_label(details, title)
	var date := Time.get_datetime_string_from_unix_time(int(record.finished_at_unix), true)
	var elapsed := float(record.elapsed_usec) / 1_000_000.0
	_add_label(details, tr(&"HISTORY_SESSION_DETAILS") % [date, elapsed, int(record.duration_seconds)], true)
	if record.exercise == "tracking":
		var time := Records.metric(record, "on_target_usec") / 1_000_000.0
		if time >= 0 and time <= elapsed:
			_add_label(details, tr(&"TRACKING_RESULT") % [time, 100.0 * time / elapsed if elapsed > 0 else 0.0])
		return
	var score := Records.metric(record, "score")
	var hits := Records.metric(record, "hits")
	var misses := Records.metric(record, "misses")
	if score >= 0:
		_add_label(details, tr(&"CLASSIC_SCORE") % score)
	if hits >= 0 and misses >= 0:
		_add_label(details, tr(&"AIM_SHOT_COUNTS") % [hits, misses])


func _add_label(parent: VBoxContainer, content: String, muted: bool = false) -> void:
	var label := Label.new()
	label.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	if muted:
		label.theme_type_variation = &"MutedLabel"
	label.text = content
	parent.add_child(label)
