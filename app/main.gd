extends PanelContainer

const HOME: StringName = &"dashboard"
const MODULES: Dictionary[StringName, StringName] = {
	HOME: &"NAV_HOME",
	&"classic_aim": &"NAV_CLASSIC_AIM",
	&"rhythm_aim": &"NAV_RHYTHM_AIM",
	&"combat_aim": &"NAV_COMBAT_AIM",
	&"custom_aim": &"NAV_CUSTOM_AIM",
	&"sensitivity_lab": &"NAV_SENSITIVITY_LAB",
	&"crosshair_lab": &"NAV_CROSSHAIR_LAB",
	&"map_academy": &"NAV_MAP_ACADEMY",
	&"competitive_academy": &"NAV_COMPETITIVE_ACADEMY",
	&"performance": &"NAV_PERFORMANCE",
	&"settings": &"NAV_SETTINGS",
}

const SettingsPanel = preload("res://app/settings_panel.gd")

@onready var settings_panel: SettingsPanel = %SettingsPanel
@onready var language_picker: OptionButton = %LanguagePicker
@onready var navigation: VBoxContainer = %Navigation
@onready var heading: Label = %Heading
@onready var dashboard: VBoxContainer = %Dashboard
@onready var unavailable: Label = %Unavailable
@onready var route_scroll: ScrollContainer = %RouteScroll

var _buttons: Dictionary[StringName, Button] = {}
var _active_route: StringName = HOME


func _ready() -> void:
	for code: String in SettingsPanel.LANGUAGES:
		language_picker.add_item(SettingsPanel.LANGUAGES[code])
		language_picker.set_item_metadata(language_picker.item_count - 1, code)
	language_picker.item_selected.connect(_select_language)
	settings_panel.locale_changed.connect(_update_language_picker)
	_update_language_picker(TranslationServer.get_locale())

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
	settings_panel.visible = route == &"settings"
	unavailable.visible = route != HOME and not settings_panel.visible
	route_scroll.scroll_vertical = 0

	var button: Button = _buttons[route]
	button.set_pressed_no_signal(true)
	button.grab_focus()

func _select_language(index: int) -> void:
	var locale: String = language_picker.get_item_metadata(index)
	if not settings_panel.set_locale_preference(locale):
		_update_language_picker(TranslationServer.get_locale())
		language_picker.tooltip_text = tr(&"SET_SAVE_ERROR")


func _update_language_picker(locale: String) -> void:
	for index: int in language_picker.item_count:
		if language_picker.get_item_metadata(index) == locale:
			language_picker.select(index)
			break
	language_picker.accessibility_name = tr(&"LANGUAGE_LABEL")
	language_picker.tooltip_text = language_picker.accessibility_name
