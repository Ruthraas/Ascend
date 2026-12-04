extends VBoxContainer

const Form = preload("res://ui/form_sections.gd")

const Config = preload("res://training/classic/classic_session_config.gd")

const History = preload("res://storage/session_history.gd")
const Records = preload("res://analytics/session_records.gd")
const Profile = preload("res://games/game_profile.gd")
const TITLES := ["CLASSIC_BASIC", "CLASSIC_GRIDSHOT", "CLASSIC_MICROSHOT", "CLASSIC_TRACKING"]

var _catalog: GridContainer
var _filter: OptionButton
var _cards: Array[PanelContainer] = []
var _launchers: Array[Button] = []
var _records: Array[Label] = []
var _best: Dictionary = {}

signal session_requested(config: Config)

@onready var exercise: OptionButton = $Exercise
@onready var duration: SpinBox = $Duration
@onready var difficulty: OptionButton = $Difficulty
@onready var status: Label = $Status


func _ready() -> void:
	for mode: int in TITLES.size():
		exercise.add_item(TITLES[mode], mode)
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
	var row := Form.pair(self, 620.0)
	move_child(row, 2)
	Form.move(self, Form.card(row), ["ExerciseLabel", "Exercise"])
	Form.move(self, Form.card(row), ["DurationLabel", "Duration"])
	Form.move(self, Form.card(row), ["DifficultyLabel", "Difficulty"])
	status.hide()
	_build_catalog()
	duration.value_changed.connect(func(_seconds: float) -> void: _refresh_records())
	difficulty.item_selected.connect(func(_index: int) -> void: _refresh_records())
	refresh_language()


func _build_catalog() -> void:
	add_theme_constant_override("separation", 12)
	var heading := Label.new()
	heading.text = "CLASSIC_CATALOG"
	heading.add_theme_font_size_override("font_size", 20)
	add_child(heading)
	_filter = OptionButton.new()
	_filter.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	_filter.custom_minimum_size = Vector2(190, 44)
	for key: String in ["CLASSIC_FILTER_ALL", "CLASSIC_FILTER_STATIC", "CLASSIC_FILTER_TRACKING"]:
		_filter.add_item(key)
	_filter.item_selected.connect(_filter_catalog)
	add_child(_filter)

	_catalog = GridContainer.new()
	_catalog.add_theme_constant_override("h_separation", 12)
	_catalog.add_theme_constant_override("v_separation", 12)
	_catalog.resized.connect(_set_catalog_columns)
	add_child(_catalog)
	for mode: int in TITLES.size():
		var title: String = TITLES[mode]
		var card := Form.card(_catalog, title)
		var panel := card.get_parent() as PanelContainer
		panel.size_flags_vertical = Control.SIZE_FILL
		_cards.append(panel)
		var description := Label.new()
		description.text = title + "_DESC"
		description.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		description.size_flags_vertical = Control.SIZE_EXPAND_FILL
		card.add_child(description)
		var record := Label.new()
		record.theme_type_variation = &"MutedLabel"
		record.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		card.add_child(record)
		_records.append(record)
		var launch := Button.new()
		launch.name = title + "_LAUNCH"
		launch.text = "CLASSIC_START"
		Form.action(launch, false, 128.0)
		launch.pressed.connect(_start_catalog_exercise.bind(mode))
		card.add_child(launch)
		_launchers.append(launch)
	_set_catalog_columns()


func open(directory: String) -> void:
	_best.clear()
	var history := History.new(directory.path_join("session_history"))
	for record: Dictionary in history.load_sessions():
		var mode: int = Config.Exercise.get(record.exercise.to_upper(), -1)
		if record.game != Profile.DEFAULT_ID or mode < 0:
			continue
		var level: int = Config.Difficulty.get(record.difficulty.to_upper(), -1)
		var value := Records.record_value(record)
		if level < 0 or value < 0:
			continue
		var key := [mode, level, int(record.duration_seconds)]
		_best[key] = maxi(_best.get(key, -1), value)
	_refresh_records()


func _refresh_records() -> void:
	for mode: int in _records.size():
		var key := [mode, difficulty.get_selected_id(), int(duration.value)]
		var value: int = _best.get(key, -1)
		if value < 0:
			_records[mode].text = "CLASSIC_RECORD_EMPTY"
		elif mode == Config.Exercise.TRACKING:
			_records[mode].text = tr(&"CLASSIC_RECORD_TIME") % (value / 1_000_000.0)
		else:
			_records[mode].text = tr(&"CLASSIC_RECORD_SCORE") % value


func _filter_catalog(index: int) -> void:
	for mode: int in _cards.size():
		_cards[mode].visible = index == 0 or ((mode == Config.Exercise.TRACKING) == (index == 2))
	_set_catalog_columns()


func _set_catalog_columns() -> void:
	_catalog.columns = 4 if _catalog.size.x >= 1050 else (2 if _catalog.size.x >= 430 else 1)


func _start_catalog_exercise(mode: int) -> void:
	exercise.select(exercise.get_item_index(mode))
	_start()


func refresh_language() -> void:
	exercise.accessibility_name = tr(&"CLASSIC_EXERCISE")
	duration.get_line_edit().accessibility_name = tr(&"CLASSIC_DURATION")
	difficulty.accessibility_name = tr(&"CLASSIC_DIFFICULTY")
	_filter.accessibility_name = tr(&"CLASSIC_CATALOG")
	for mode: int in _launchers.size():
		_launchers[mode].accessibility_name = tr(TITLES[mode])
	_refresh_records()


func select_preset(mode: String, level: String, seconds: int) -> void:
	var mode_id: int = Config.Exercise.get(mode.to_upper(), Config.Exercise.GRIDSHOT)
	var level_id: int = Config.Difficulty.get(level.to_upper(), Config.Difficulty.NORMAL)
	exercise.select(exercise.get_item_index(mode_id))
	difficulty.select(difficulty.get_item_index(level_id))
	duration.value = clampi(seconds, Config.MIN_DURATION_SECONDS, Config.MAX_DURATION_SECONDS)
	_refresh_records()


func _start() -> void:
	duration.apply()
	var config := Config.create(int(duration.value), difficulty.get_selected_id(), exercise.get_selected_id(), randi())
	if config == null:
		status.text = "CLASSIC_INVALID_CONFIG"
		status.show()
		return
	status.text = ""
	session_requested.emit(config)


func show_launch_error() -> void:
	status.text = "CLASSIC_LAUNCH_ERROR"
	status.show()
