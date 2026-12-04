extends VBoxContainer

const Form = preload("res://ui/form_sections.gd")

const Config = preload("res://training/classic/classic_session_config.gd")

signal session_requested(config: Config)

@onready var exercise: OptionButton = $Exercise
@onready var duration: SpinBox = $Duration
@onready var difficulty: OptionButton = $Difficulty
@onready var status: Label = $Status


func _ready() -> void:
	exercise.add_item("CLASSIC_BASIC", Config.Exercise.BASIC)
	exercise.add_item("CLASSIC_GRIDSHOT", Config.Exercise.GRIDSHOT)
	exercise.add_item("CLASSIC_MICROSHOT", Config.Exercise.MICROSHOT)
	exercise.add_item("CLASSIC_TRACKING", Config.Exercise.TRACKING)
	exercise.select(1)
	duration.min_value = Config.MIN_DURATION_SECONDS
	duration.max_value = Config.MAX_DURATION_SECONDS
	duration.value = 30
	difficulty.add_item("CLASSIC_EASY", Config.Difficulty.EASY)
	difficulty.add_item("CLASSIC_NORMAL", Config.Difficulty.NORMAL)
	difficulty.add_item("CLASSIC_HARD", Config.Difficulty.HARD)
	difficulty.select(1)
	$Start.pressed.connect(_start)
	Form.action($Start, true)
	var row := Form.pair(self, 540.0)
	move_child(row, 2)
	Form.move(self, Form.card(row), ["DurationLabel", "Duration"])
	Form.move(self, Form.card(row), ["DifficultyLabel", "Difficulty"])
	refresh_language()


func refresh_language() -> void:
	exercise.accessibility_name = tr(&"CLASSIC_EXERCISE")
	duration.get_line_edit().accessibility_name = tr(&"CLASSIC_DURATION")
	difficulty.accessibility_name = tr(&"CLASSIC_DIFFICULTY")


func select_preset(mode: String, level: String, seconds: int) -> void:
	var mode_id: int = Config.Exercise.get(mode.to_upper(), Config.Exercise.GRIDSHOT)
	var level_id: int = Config.Difficulty.get(level.to_upper(), Config.Difficulty.NORMAL)
	exercise.select(exercise.get_item_index(mode_id))
	difficulty.select(difficulty.get_item_index(level_id))
	duration.value = clampi(seconds, Config.MIN_DURATION_SECONDS, Config.MAX_DURATION_SECONDS)


func _start() -> void:
	duration.apply()
	var config := Config.create(int(duration.value), difficulty.get_selected_id(), exercise.get_selected_id(), randi())
	if config == null:
		status.text = "CLASSIC_INVALID_CONFIG"
		return
	status.text = ""
	session_requested.emit(config)


func show_launch_error() -> void:
	status.text = "CLASSIC_LAUNCH_ERROR"
