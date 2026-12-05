extends VBoxContainer

const Form = preload("res://ui/form_sections.gd")

const Presets = preload("res://storage/crosshair_store.gd")
const Reticle = preload("res://ui/crosshair_reticle.gd")

signal practice_requested

var _store: Presets
var _values: Dictionary
var _slot: int

@onready var picker: OptionButton = $Preset
@onready var color: ColorPickerButton = $Color
@onready var dot: CheckButton = $Dot
@onready var preview: Reticle = $Preview
@onready var message: Label = $Message
@onready var controls: Dictionary[String, SpinBox] = {
	"thickness": $Thickness, "length": $Length, "gap": $Gap, "outline": $Outline,
}


func _ready() -> void:
	for id: int in Presets.PRESET_COUNT:
		picker.add_item("", id)
	refresh_language()
	picker.item_selected.connect(_show_slot)
	color.color_changed.connect(func(_value: Color) -> void: _refresh_preview())
	dot.toggled.connect(func(_value: bool) -> void: _refresh_preview())
	for field: String in controls:
		var spin := controls[field]
		var range_values: Vector2i = Presets.SLIDERS[field]
		spin.min_value = range_values.x
		spin.max_value = range_values.y
		spin.value_changed.connect(func(_value: float) -> void: _refresh_preview())
	$Save.pressed.connect(save_current)
	$Practice.pressed.connect(_practice)
	Form.action($Save, true, 144.0)
	Form.action($Practice, false, 144.0)
	var row := Form.pair(self, 660.0)
	move_child(row, 0)
	var preview_card := Form.card(row, "CROSSHAIR_PREVIEW_SECTION")
	preview.custom_minimum_size.y = 240.0
	preview.reparent(preview_card)
	var actions := HFlowContainer.new()
	actions.add_theme_constant_override("h_separation", 8)
	actions.add_theme_constant_override("v_separation", 8)
	preview_card.add_child(actions)
	Form.move(self, actions, ["Save", "Practice"])
	message.reparent(preview_card)
	var editor := Form.card(row, "CROSSHAIR_EDITOR_SECTION")
	Form.move(self, editor, ["PresetLabel", "Preset", "ColorLabel", "Color", "ThicknessLabel", "Thickness",
		"LengthLabel", "Length", "GapLabel", "Gap", "OutlineLabel", "Outline", "Dot"])


func open(directory: String) -> void:
	_store = Presets.new(directory)
	_values = _store.load_settings()
	picker.select(_values.active)
	_show_slot(_values.active)


func refresh_language() -> void:
	for index: int in picker.item_count:
		picker.set_item_text(index, tr(&"CROSSHAIR_SLOT") % (index + 1))


func _show_slot(index: int) -> void:
	_slot = index
	var values: Dictionary = _values.presets[index]
	color.color = Color.html(values.color)
	dot.set_pressed_no_signal(values.dot)
	for field: String in controls:
		controls[field].set_value_no_signal(values[field])
	preview.apply_preset(values)
	message.text = ""


func _edited_preset() -> Dictionary:
	var values := {"color": color.color.to_html(false), "dot": dot.button_pressed}
	for field: String in controls:
		values[field] = int(controls[field].value)
	return values


func _refresh_preview() -> void:
	message.text = "" if preview.apply_preset(_edited_preset()) else "CROSSHAIR_VISIBLE_REQUIRED"


func save_current() -> bool:
	for spin: SpinBox in controls.values():
		spin.apply()
	var preset := Presets.validate_preset(_edited_preset())
	if preset.is_empty():
		message.text = "CROSSHAIR_VISIBLE_REQUIRED"
		return false
	var updated := _values.duplicate(true)
	updated.active = _slot
	updated.presets[_slot] = preset
	if _store.save_settings(updated) != OK:
		message.text = "SET_SAVE_ERROR"
		return false
	_values = updated
	preview.apply_preset(preset)
	message.text = "CROSSHAIR_SAVED"
	return true


func _practice() -> void:
	if save_current():
		practice_requested.emit()
