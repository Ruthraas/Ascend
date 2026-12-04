extends VBoxContainer

const Config = preload("res://training/custom/custom_exercise.gd")

signal practice_requested(config: Config)

var _fields: Dictionary[String, LineEdit] = {}

@onready var fields: VBoxContainer = $Fields
@onready var movement: OptionButton = $Movement
@onready var difficulty: OptionButton = $Difficulty
@onready var status: Label = $Status


func _ready() -> void:
	for field: String in Config.LIMITS:
		var limits: Array = Config.LIMITS[field]
		var label := Label.new()
		label.text = _field_key(field)
		label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		fields.add_child(label)
		var input := LineEdit.new()
		input.text = str(limits[2])
		input.custom_minimum_size.y = 36
		input.max_length = 24
		input.accessibility_name = tr(_field_key(field))
		input.text_submitted.connect(func(_text: String) -> void: _start())
		fields.add_child(input)
		_fields[field] = input
	for key: String in Config.MOVEMENT:
		movement.add_item(key)
	for level: String in ["CLASSIC_EASY", "CLASSIC_NORMAL", "CLASSIC_HARD"]:
		difficulty.add_item(level)
	difficulty.select(1)
	$Start.pressed.connect(_start)


func edit(config: Config) -> void:
	for field: String in Config.LIMITS:
		_fields[field].text = str(config.get(field))
	movement.select(config.movement)
	difficulty.select(config.difficulty)


func refresh_language() -> void:
	for field: String in _fields:
		_fields[field].accessibility_name = tr(_field_key(field))
	status.text = ""


func show_launch_error() -> void:
	status.text = tr(&"CLASSIC_LAUNCH_ERROR")


func _start() -> void:
	var values := {"movement": movement.selected, "difficulty": difficulty.selected}
	for field: String in _fields:
		var text := _fields[field].text.strip_edges().replace(",", ".")
		values[field] = text.to_float() if text.is_valid_float() else NAN
	var invalid := Config.invalid_field(values)
	if not invalid.is_empty():
		var limits: Array = Config.LIMITS.get(invalid, [])
		status.text = tr(&"CUSTOM_INVALID_FIELD") % tr(_field_key(invalid))
		if not limits.is_empty():
			status.text += "\n" + tr(&"CUSTOM_FIELD_LIMITS") % [str(limits[0]), str(limits[1])]
			_fields[invalid].grab_focus()
		return
	status.text = ""
	practice_requested.emit(Config.create(values))


static func _field_key(field: String) -> StringName:
	return StringName("CUSTOM_" + field.to_upper())
