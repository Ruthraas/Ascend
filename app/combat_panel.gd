extends GridContainer

signal drill_requested(mode: int, difficulty: int)

const MODES := ["COMBAT_STRAFE", "COMBAT_STOP", "COMBAT_DEADZONE", "COMBAT_PEEK", "COMBAT_JIGGLE", "COMBAT_WIDE", "COMBAT_PLACEMENT", "COMBAT_HEAD_TRACKING", "COMBAT_TAP", "COMBAT_BURST", "COMBAT_SPRAY", "COMBAT_DISCIPLINE"]


func _ready() -> void:
	add_theme_constant_override("h_separation", 12)
	add_theme_constant_override("v_separation", 12)
	resized.connect(_set_columns)
	for index: int in MODES.size():
		var button := Button.new()
		button.text = MODES[index]
		button.custom_minimum_size.y = 52
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		button.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		button.pressed.connect(drill_requested.emit.bind(index, 1))
		add_child(button)


func _add_duel_options() -> void:
	var labels := ["COMBAT_DUEL_EASY", "COMBAT_DUEL_NORMAL", "COMBAT_DUEL_HARD"]
	for index: int in labels.size():
		var button := Button.new()
		button.text = labels[index]
		button.custom_minimum_size.y = 52
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		button.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		button.pressed.connect(drill_requested.emit.bind(MODES.size(), index))
		add_child(button)


func _set_columns() -> void:
	columns = 3 if size.x >= 820 else (2 if size.x >= 460 else 1)