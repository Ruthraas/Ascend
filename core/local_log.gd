extends Node

const Sink = preload("res://core/local_log_sink.gd")

var _sink := Sink.new()


func _ready() -> void:
	var result := record(Sink.Level.INFO, Sink.Event.STARTUP)
	if result != OK:
		push_warning(
			"Ascend could not write its startup log (%s). Check free disk space and write access to Ascend's app data folder."
			% error_string(result)
		)


func record(level: Sink.Level, event: Sink.Event, error: Error = OK) -> Error:
	return _sink.write(level, event, error)
