extends VBoxContainer

const Form = preload("res://ui/form_sections.gd")

const Analysis = preload("res://labs/sensitivity_analysis.gd")
const Comparison = preload("res://labs/sensitivity_comparison.gd")
const History = preload("res://storage/session_history.gd")

signal comparison_requested(plan: Comparison)

const Profile = preload("res://games/game_profile.gd")
const Calculator = preload("res://labs/sensitivity_calculator.gd")
const PROFILE_DIRECTORY := "res://games/profiles"

var _profiles: Array[Profile] = []
var _initialized := false
var _records: Array[Dictionary] = []

@onready var source: OptionButton = $Source
@onready var target: OptionButton = $Target
@onready var sensitivity: LineEdit = $Sensitivity
@onready var dpi: LineEdit = $DPI
@onready var target_dpi: LineEdit = $TargetDPI
@onready var result: Label = $Result
@onready var converted: Label = $Converted


func _ready() -> void:
	$StartComparison.pressed.connect(_start_comparison)
	Form.action($StartComparison, true, 274.0)
	var row := Form.pair(self, 560.0)
	move_child(row, 0)
	Form.move(self, Form.card(row), ["SourceLabel", "Source", "SensitivityLabel", "Sensitivity", "DPILabel", "DPI", "Result"])
	Form.move(self, Form.card(row), ["TargetLabel", "Target", "TargetDPILabel", "TargetDPI", "Converted"])
	$Divider.hide()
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
	_records = History.new(directory.path_join(Comparison.DIRECTORY)).load_sessions()
	refresh_language()


func refresh_language() -> void:
	refresh_results()
	_render_comparisons()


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


func _start_comparison() -> void:
	if _profiles.is_empty() or _profiles[source.selected].id != Profile.DEFAULT_ID:
		show_comparison_error()
		return
	var plan := Comparison.create(_parse(sensitivity.text), _parse(dpi.text), randi())
	if plan == null or not is_finite(Calculator.centimeters_per_turn(plan.candidates[0], plan.dpi, _profiles[source.selected])) or not is_finite(Calculator.centimeters_per_turn(plan.candidates[1], plan.dpi, _profiles[source.selected])):
		show_comparison_error()
		return
	$TrialStatus.hide()
	comparison_requested.emit(plan)


func show_comparison_error() -> void:
	$TrialStatus.show()


func _render_comparisons() -> void:
	for child: Node in $TrialHistory.get_children():
		$TrialHistory.remove_child(child)
		child.queue_free()
	var report := Analysis.analyze(_records)
	$AnalysisTitle.visible = not _records.is_empty()
	$Analysis.visible = not _records.is_empty()
	var lines := PackedStringArray()
	for row: Dictionary in report.rows:
		lines.append(tr(&"TRIAL_ANALYSIS_ROW") % [_format(row.sensitivity), row.accuracy, row.spread, row.overshoot, row.undershoot, row.endpoints])
	match report.status:
		"range":
			lines.append(tr(&"TRIAL_ANALYSIS_RANGE") % [_format(report.min), _format(report.max), report.dpi, maxi(report.low_votes, report.high_votes), report.pairs])
		"tie":
			lines.append(tr(&"TRIAL_ANALYSIS_TIE"))
		"inconclusive":
			lines.append(tr(&"TRIAL_ANALYSIS_NOISY") % [report.low_votes, report.high_votes])
		_:
			lines.append(tr(&"TRIAL_ANALYSIS_INSUFFICIENT"))
	$Analysis.text = "\n".join(lines)
	$TrialEmpty.visible = _records.is_empty()
	for entry: Dictionary in _records.slice(0, Comparison.TOTAL):
		if not Comparison.TASK_LABELS.has(entry.get("task")) or not entry.has("order") or not entry.has("repetition") or not entry.has("sensitivity"):
			continue
		var item := Label.new()
		item.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		item.text = Comparison.description(entry, Comparison.TOTAL)
		$TrialHistory.add_child(item)


static func _parse(text: String) -> float:
	var value := text.strip_edges().replace(",", ".")
	return value.to_float() if value.is_valid_float() else NAN


static func _format(value: float) -> String:
	if value < 0.000001 or value >= 1_000_000_000.0:
		return String.num_scientific(value)
	return String.num(value, 9)
