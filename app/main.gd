extends PanelContainer

const HOME: StringName = &"dashboard"
const MODULES: Dictionary[StringName, String] = {
	HOME: "Início",
	&"classic_aim": "Classic Aim",
	&"rhythm_aim": "Rhythm Aim",
	&"combat_aim": "Combat Aim",
	&"custom_aim": "Custom Aim",
	&"sensitivity_lab": "Sensitivity Lab",
	&"crosshair_lab": "Crosshair Lab",
	&"map_academy": "Map Academy",
	&"competitive_academy": "Competitive Academy",
	&"performance": "Desempenho",
	&"settings": "Configurações",
}

@onready var navigation: VBoxContainer = %Navigation
@onready var heading: Label = %Heading
@onready var dashboard: VBoxContainer = %Dashboard
@onready var unavailable: Label = %Unavailable
@onready var route_scroll: ScrollContainer = %RouteScroll

var _buttons: Dictionary[StringName, Button] = {}
var _active_route: StringName = HOME


func _ready() -> void:
	var route_group := ButtonGroup.new()
	for route: StringName in MODULES:
		var button := Button.new()
		button.text = MODULES[route]
		button.alignment = HORIZONTAL_ALIGNMENT_LEFT
		button.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		button.custom_minimum_size.y = 44
		button.toggle_mode = true
		button.button_group = route_group
		button.pressed.connect(_open_route.bind(route))
		navigation.add_child(button)
		_buttons[route] = button
	%ClassicShortcut.pressed.connect(_open_route.bind(&"classic_aim"))
	_open_route(HOME)


func _unhandled_key_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"ui_cancel") and _active_route != HOME:
		_open_route(HOME)
		get_viewport().set_input_as_handled()


func _open_route(route: StringName) -> void:
	_active_route = route
	heading.text = MODULES[route]
	dashboard.visible = route == HOME
	unavailable.visible = route != HOME
	route_scroll.scroll_vertical = 0

	var button: Button = _buttons[route]
	button.set_pressed_no_signal(true)
	button.grab_focus()
