extends VBoxContainer

const Profile = preload("res://games/game_profile.gd")
const Calculator = preload("res://labs/sensitivity_calculator.gd")
const PROFILE_DIRECTORY := "res://games/profiles"

var _profiles: Array[Profile] = []
var _initialized := false

@onready var source: OptionButton = $Source
@onready var target: OptionButton = $Target
@onready var sensitivity: LineEdit = $Sensitivity
@onready var dpi: LineEdit = $DPI
@onready var target_dpi: LineEdit = $TargetDPI
@onready var result: Label = $Result
@onready var converted: Label = $Converted


func _ready() -> void:
	for input: LineEdit in [sensitivity, dpi, target_dpi]:
		input.text_changed.connect(func(_text: String) -> void: refresh_results())
	for picker: OptionButton in [source, target]:
		picker.item_selected.connect(func(_index: int) -> void: refresh_results())


func open(directory: String) -> void:
	if not _initialized:
		_initialized = true
		for filename: String in DirAccess.get_files_at(PROFILE_DIRECTORY):
			if filename.get_extension() != "json":
				continue
			var profile := Profile.load_profile(filename.get_basename(), PROFILE_DIRECTORY)
			if profile == null:
				continue
			_profiles.append(profile)
			source.add_item(profile.display_name)
			target.add_item(profile.display_name)
			if profile.id == Profile.DEFAULT_ID:
				var index := _profiles.size() - 1
				source.select(index)
				target.select(index)
		if not _profiles.is_empty():
			var active := _profiles[source.selected]
			var preferences := active.settings_store(directory).load_settings()
			sensitivity.text = str(preferences.sensitivity)
			dpi.text = str(preferences.dpi)
			target_dpi.text = dpi.text
	refresh_results()


func refresh_results() -> void:
	if _profiles.is_empty():
		result.text = tr(&"SENS_LAB_NO_PROFILE")
		converted.text = ""
		return
	var value := _parse(sensitivity.text)
	var current_dpi := _parse(dpi.text)
	var effective := Calculator.edpi(value, current_dpi)
	var distance := Calculator.centimeters_per_turn(value, current_dpi, _profiles[source.selected])
	var equivalent := Calculator.convert(value, current_dpi, _profiles[source.selected], _parse(target_dpi.text), _profiles[target.selected])
	result.text = tr(&"SENS_LAB_RESULT") % [_format(effective), _format(distance)] if is_finite(distance) else tr(&"SENS_LAB_INVALID")
	converted.text = tr(&"SENS_LAB_CONVERTED") % _format(equivalent) if is_finite(equivalent) else tr(&"SENS_LAB_INVALID_TARGET")


static func _parse(text: String) -> float:
	var value := text.strip_edges().replace(",", ".")
	return value.to_float() if value.is_valid_float() else NAN


static func _format(value: float) -> String:
	if value < 0.000001 or value >= 1_000_000_000.0:
		return String.num_scientific(value)
	return String.num(value, 9)
