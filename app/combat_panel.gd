extends VBoxContainer

const Form = preload("res://ui/form_sections.gd")
const BotDuel = preload("res://training/combat/bot_duel.gd")

signal drill_requested(mode: int, difficulty: int)

const MODES := [
	"COMBAT_STRAFE", "COMBAT_STOP", "COMBAT_DEADZONE", "COMBAT_PEEK",
	"COMBAT_JIGGLE", "COMBAT_WIDE", "COMBAT_PLACEMENT", "COMBAT_HEAD_TRACKING",
	"COMBAT_TAP", "COMBAT_BURST", "COMBAT_SPRAY", "COMBAT_DISCIPLINE",
]
const SECTIONS := {
	"COMBAT_MOVEMENT_SECTION": [0, 1, 2],
	"COMBAT_POSITION_SECTION": [3, 4, 5, 6, 7],
	"COMBAT_FIRE_SECTION": [8, 9, 10, 11],
}
const DUEL_OPTIONS := ["COMBAT_DUEL_EASY", "COMBAT_DUEL_NORMAL", "COMBAT_DUEL_HARD"]


var _launch_buttons: Array[Button] = []


func _ready() -> void:
	add_theme_constant_override("separation", 20)
	for section: String in SECTIONS:
		var grid := GridContainer.new()
		grid.add_theme_constant_override("h_separation", 12)
		grid.add_theme_constant_override("v_separation", 12)
		_add_label(self, section).add_theme_font_size_override("font_size", 20)
		add_child(grid)
		grid.resized.connect(_set_columns.bind(grid))
		for mode: int in SECTIONS[section]:
			var title: String = MODES[mode]
			var card := Form.card(grid, title)
			card.get_parent().size_flags_vertical = Control.SIZE_FILL
			var description := _add_label(card, title + "_HELP")
			description.theme_type_variation = &"MutedLabel"
			description.size_flags_vertical = Control.SIZE_EXPAND_FILL
			_add_button(card, title, "CLASSIC_START", mode, 1)
		_set_columns(grid)

	var duel := Form.card(self, "COMBAT_DUEL_SECTION")
	_add_label(duel, "COMBAT_DUEL_HELP").theme_type_variation = &"MutedLabel"
	var options := HFlowContainer.new()
	options.add_theme_constant_override("h_separation", 8)
	options.add_theme_constant_override("v_separation", 8)
	duel.add_child(options)
	for difficulty: int in DUEL_OPTIONS.size():
		var title: String = DUEL_OPTIONS[difficulty]
		_add_button(options, title, title, BotDuel.MODE, difficulty)


func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED:
		for button: Button in _launch_buttons:
			button.accessibility_name = tr(button.name)


func _add_label(parent: Control, key: String) -> Label:
	var label := Label.new()
	label.text = key
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	parent.add_child(label)
	return label


func _add_button(parent: Control, title: String, text: String, mode: int, difficulty: int) -> void:
	var button := Button.new()
	button.name = title
	button.text = text
	button.tooltip_text = title
	button.accessibility_name = tr(title)
	Form.action(button, false, 128.0)
	button.pressed.connect(drill_requested.emit.bind(mode, difficulty))
	parent.add_child(button)
	_launch_buttons.append(button)


func _set_columns(grid: GridContainer) -> void:
	grid.columns = 3 if grid.size.x >= 740 else (2 if grid.size.x >= 460 else 1)
