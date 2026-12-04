extends VBoxContainer

signal exercise_requested(exercise: String, difficulty: String, duration: int)
signal history_requested

const Progress = preload("res://analytics/dashboard_progress.gd")
const History = preload("res://storage/session_history.gd")
const EXERCISES := {"basic": "CLASSIC_BASIC", "gridshot": "CLASSIC_GRIDSHOT", "microshot": "CLASSIC_MICROSHOT", "tracking": "CLASSIC_TRACKING"}

const DIFFICULTIES := {"easy": "CLASSIC_EASY", "normal": "CLASSIC_NORMAL", "hard": "CLASSIC_HARD"}

@onready var routine: VBoxContainer = $Routine
@onready var daily: Label = $Daily
@onready var lifetime: Label = $Lifetime
@onready var rationale: Label = $Rationale
@onready var recommendation: Button = $Recommendation
@onready var recent: VBoxContainer = $Recent
@onready var empty: Label = $Empty

var _sessions: Array[Dictionary] = []
var _suggested_exercise: String


func _ready() -> void:
	recommendation.pressed.connect(func() -> void: exercise_requested.emit(_suggested_exercise, "normal", 30))
	$History.pressed.connect(func() -> void: history_requested.emit())


func refresh(directory: String) -> void:
	_sessions = History.new(directory.path_join("session_history")).load_sessions()
	refresh_language()


func refresh_language() -> void:
	var offset: int = Time.get_time_zone_from_system().bias
	var result := Progress.summarize(_sessions, Time.get_date_string_from_system(), offset)
	daily.text = tr(&"HOME_DAILY_PROGRESS") % result.today.size()
	lifetime.text = tr(&"HOME_TOTAL_COMPLETE") % result.completed
	for child: Node in routine.get_children():
		routine.remove_child(child)
		child.queue_free()
	for exercise: String in Progress.ROUTINE:
		var name_key: String = EXERCISES[exercise]
		var label_key := &"HOME_ROUTINE_DONE" if result.today.has(exercise) else &"HOME_TRAIN_EXERCISE"
		_add_shortcut(routine, tr(label_key) % tr(name_key), exercise, "normal", 30)
	var suggestion: Dictionary = result.recommendation
	_suggested_exercise = suggestion.exercise
	recommendation.visible = suggestion.reason in ["accuracy", "tracking"]
	if recommendation.visible:
		recommendation.text = tr(&"HOME_TRAIN_EXERCISE") % tr(EXERCISES[_suggested_exercise])
	match suggestion.reason:
		"accuracy":
			rationale.text = tr(&"HOME_LOW_ACCURACY") % [suggestion.percent, suggestion.count]
		"tracking":
			rationale.text = tr(&"HOME_LOW_TRACKING") % [suggestion.percent, suggestion.count]
		"insufficient":
			rationale.text = tr(&"HOME_ROUTINE_COMPLETE") if result.today.size() == 3 else tr(&"HOME_MORE_SAMPLES")
		_:
			rationale.text = tr(&"HOME_ROUTINE_COMPLETE") if result.today.size() == 3 else tr(&"HOME_NEXT_ROUTINE")
	for child: Node in recent.get_children():
		recent.remove_child(child)
		child.queue_free()
	empty.visible = result.recent.is_empty()
	for record: Dictionary in result.recent:
		var level := tr(DIFFICULTIES.get(record.difficulty, "CLASSIC_NORMAL"))
		var seconds := int(record.duration_seconds)
		var text := tr(&"HOME_REPEAT_EXERCISE") % [tr(EXERCISES[record.exercise]), level, seconds]
		_add_shortcut(recent, text, record.exercise, record.difficulty, seconds)


func _add_shortcut(parent: VBoxContainer, text: String, exercise: String, difficulty: String, seconds: int) -> void:
	var button := Button.new()
	button.custom_minimum_size.y = 44
	button.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	button.text = text
	button.pressed.connect(exercise_requested.emit.bind(exercise, difficulty, seconds))
	parent.add_child(button)