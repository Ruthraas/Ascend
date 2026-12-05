extends VBoxContainer

const Form = preload("res://ui/form_sections.gd")

const Config = preload("res://training/custom/custom_exercise.gd")

const Presets = preload("res://storage/custom_preset_store.gd")

signal practice_requested(config: Config)

var _store: Presets
var _records: Array[Dictionary] = []
var _pending_export: Config
var _pending_name: String
var _fields: Dictionary[String, LineEdit] = {}

@onready var preset_picker: OptionButton = $PresetPicker
@onready var preset_name: LineEdit = $PresetName
@onready var import_dialog: FileDialog = $ImportDialog
@onready var export_dialog: FileDialog = $ExportDialog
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
	$PresetActions/Save.pressed.connect(_save_preset)
	$PresetActions/Import.pressed.connect(import_dialog.popup_centered_ratio.bind(0.8))
	$PresetActions/Export.pressed.connect(_open_export)
	preset_picker.item_selected.connect(_load_preset)
	import_dialog.file_selected.connect(_import_preset)
	export_dialog.file_selected.connect(_export_preset)
	var start := $Start as Button
	Form.action(start, true)
	var row := Form.pair(self, 640.0)
	move_child(row, 0)
	var left := VBoxContainer.new()
	left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left.add_theme_constant_override("separation", 16)
	row.add_child(left)
	Form.move(self, Form.card(left, "CUSTOM_PRESETS_SECTION"), ["PresetPicker", "PresetName", "PresetActions"])
	var rules := Form.card(left, "CUSTOM_RULES_SECTION")
	Form.move(self, rules, ["MovementLabel", "Movement", "DifficultyLabel", "Difficulty", "Start", "Status"])
	fields.reparent(Form.card(row, "CUSTOM_TARGETS_SECTION"))


func open(directory: String) -> void:
	_store = Presets.new(directory)
	_refresh_presets()


func _refresh_presets() -> void:
	if _store == null:
		return
	_records = _store.list_presets()
	preset_picker.clear()
	preset_picker.add_item(tr(&"CUSTOM_PRESETS_PICKER"))
	for record: Dictionary in _records:
		preset_picker.add_item(record.name)


func _load_preset(index: int) -> void:
	if index <= 0 or index > _records.size():
		return
	var record := _records[index - 1]
	preset_name.text = record.name
	edit(record.config)
	status.text = ""


func _save_preset() -> void:
	var config := _read_config()
	if config == null:
		return
	var result := _store.save_preset(preset_name.text, config)
	_show_preset_result(result)
	if result == OK:
		_refresh_presets()


func _import_preset(path: String) -> void:
	var result := _store.import_preset(path)
	_show_preset_result(result)
	if result == OK:
		_refresh_presets()


func _open_export() -> void:
	var config := _read_config()
	if config == null:
		return
	_pending_export = config
	_pending_name = preset_name.text
	export_dialog.current_file = "ascend-preset.json"
	export_dialog.popup_centered_ratio(0.8)


func _export_preset(path: String) -> void:
	_show_preset_result(Presets.export_preset(path, _pending_name, _pending_export))
	_pending_export = null
	_pending_name = ""


func _show_preset_result(result: Error) -> void:
	match result:
		OK: status.text = tr(&"CUSTOM_PRESET_OK")
		ERR_ALREADY_EXISTS: status.text = tr(&"CUSTOM_PRESET_DUPLICATE")
		ERR_UNAVAILABLE: status.text = tr(&"CUSTOM_PRESET_VERSION")
		ERR_FILE_CORRUPT: status.text = tr(&"CUSTOM_PRESET_CORRUPT")
		ERR_INVALID_PARAMETER: status.text = tr(&"CUSTOM_PRESET_INVALID")
		_: status.text = tr(&"CUSTOM_PRESET_IO")


func edit(config: Config) -> void:
	for field: String in Config.LIMITS:
		_fields[field].text = str(config.get(field))
	movement.select(config.movement)
	difficulty.select(config.difficulty)


func refresh_language() -> void:
	for field: String in _fields:
		_fields[field].accessibility_name = tr(_field_key(field))
	status.text = ""
	_refresh_presets()


func show_launch_error() -> void:
	status.text = tr(&"CLASSIC_LAUNCH_ERROR")


func _start() -> void:
	var config := _read_config()
	if config != null:
		practice_requested.emit(config)


func _read_config() -> Config:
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
		return null
	status.text = ""
	return Config.create(values)


static func _field_key(field: String) -> StringName:
	return StringName("CUSTOM_" + field.to_upper())
