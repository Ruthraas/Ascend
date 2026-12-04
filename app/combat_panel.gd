extends VBoxContainer

signal drill_requested(mode: int)

const MODES := ["COMBAT_STRAFE", "COMBAT_STOP", "COMBAT_DEADZONE", "COMBAT_PEEK", "COMBAT_JIGGLE", "COMBAT_WIDE"]


func _ready() -> void:
	for index: int in MODES.size():
		var button := Button.new()
		button.text = MODES[index]
		button.custom_minimum_size.y = 44
		button.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		button.pressed.connect(drill_requested.emit.bind(index))
		add_child(button)
