extends RefCounted

const SEMIBOLD = preload("res://ui/ascend_semibold.tres")


static func pair(parent: Control, width: float = 640.0) -> BoxContainer:
	var row := BoxContainer.new()
	row.add_theme_constant_override("separation", 16)
	parent.add_child(row)
	row.resized.connect(func() -> void: row.vertical = row.size.x < width)
	row.vertical = true
	return row


static func card(parent: Control, title: String = "") -> VBoxContainer:
	var panel := PanelContainer.new()
	panel.theme_type_variation = &"CardPanel"
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	panel.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	parent.add_child(panel)
	var body := VBoxContainer.new()
	body.add_theme_constant_override("separation", 8)
	panel.add_child(body)
	if not title.is_empty():
		var label := Label.new()
		label.text = title
		label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		label.add_theme_font_override("font", SEMIBOLD)
		label.add_theme_font_size_override("font_size", 18)
		body.add_child(label)
	return body


static func move(source: Node, target: Control, names: Array[String]) -> void:
	for node_name: String in names:
		source.get_node(node_name).reparent(target)


static func action(button: Button, primary: bool = false, width: float = 188.0) -> void:
	button.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	button.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	button.custom_minimum_size = Vector2(width, 44)
	if primary:
		button.theme_type_variation = &"PrimaryButton"
