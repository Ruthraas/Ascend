class_name SensitivityComparison
extends RefCounted

const Calculator = preload("res://labs/sensitivity_calculator.gd")
const History = preload("res://storage/session_history.gd")
const TASKS: Array[String] = ["short", "long", "micro"]
const ORDER: Array[int] = [0, 1, 1, 0]
const TOTAL: int = 12
const SECONDS: int = 10
const DIRECTORY := "sensitivity_history"
const TASK_LABELS := {"short": "TRIAL_SHORT", "long": "TRIAL_LONG", "micro": "TRIAL_MICRO"}

var id: String
var dpi: int
var candidates: Array[float] = []
var seed_value: int
var index: int = 0


static func create(base: float, dpi_value: float, seed_input: int) -> SensitivityComparison:
	var low := base * 0.9
	var high := base * 1.1
	if not is_finite(Calculator.edpi(low, dpi_value)) or not is_finite(Calculator.edpi(high, dpi_value)):
		return null
	var comparison := SensitivityComparison.new()
	comparison.id = History.new_id()
	comparison.dpi = int(dpi_value)
	comparison.candidates.assign([low, high])
	comparison.seed_value = seed_input
	return comparison


func current() -> Dictionary:
	var block := floori(float(index) / TASKS.size())
	var candidate := ORDER[block]
	return {
		"order": index + 1,
		"candidate": candidate,
		"repetition": 1 if block < 2 else 2,
		"task": TASKS[index % TASKS.size()],
		"sensitivity": candidates[candidate],
	}


func has_next() -> bool:
	return index + 1 < TOTAL


func advance() -> bool:
	if not has_next():
		return false
	index += 1
	return true


static func description(sample: Dictionary, total: int) -> String:
	return TranslationServer.translate(&"TRIAL_SAMPLE") % [
		int(sample.order), total, TranslationServer.translate(TASK_LABELS[sample.task]),
		int(sample.repetition), String.num_scientific(sample.sensitivity),
	]
