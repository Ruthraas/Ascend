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

const CLASSIC: StringName = &"classic_aim"
const COMBAT_ARENA_PATH: String = "res://training/combat/combat_arena.tscn"
const RHYTHM_ARENA_PATH: String = "res://training/aim/arena/rhythm_arena.tscn"
const CUSTOM_ARENA_PATH: String = "res://training/aim/arena/custom_arena.tscn"
const CustomAimPanel = preload("res://app/custom_aim_panel.gd")
const CustomExercise = preload("res://training/custom/custom_exercise.gd")
const ARENA_PATH: String = "res://training/aim/arena/arena_preview.tscn"
const Comparison = preload("res://labs/sensitivity_comparison.gd")
const CrosshairPanel = preload("res://app/crosshair_panel.gd")
const ClassicSetup = preload("res://app/classic_setup.gd")
const ClassicConfig = preload("res://training/classic/classic_session_config.gd")
const RhythmMetronome = preload("res://app/rhythm_metronome.gd")
const Dashboard = preload("res://app/dashboard.gd")
const SensitivityPanel = preload("res://app/sensitivity_panel.gd")
const HistoryPanel = preload("res://app/history_panel.gd")
const SettingsPanel = preload("res://app/settings_panel.gd")

@onready var crosshair_panel: CrosshairPanel = %CrosshairPanel
@onready var custom_aim_panel: CustomAimPanel = %CustomAimPanel
@onready var map_panel = %MapPanel
@onready var combat_panel = %CombatPanel
@onready var sensitivity_panel: SensitivityPanel = %SensitivityPanel
@onready var rhythm_metronome: RhythmMetronome = %RhythmMetronome
@onready var history_panel: HistoryPanel = %HistoryPanel
@onready var classic_setup: ClassicSetup = %ClassicSetup
@onready var settings_panel: SettingsPanel = %SettingsPanel
@onready var language_picker: OptionButton = %LanguagePicker
@onready var navigation: VBoxContainer = %Navigation
@onready var heading: Label = %Heading
@onready var dashboard: Dashboard = %Dashboard
@onready var unavailable: Label = %Unavailable
@onready var route_scroll: ScrollContainer = %RouteScroll

var initial_custom_exercise: CustomExercise
var initial_route: StringName = HOME
var _buttons: Dictionary[StringName, Button] = {}
var _active_route: StringName = HOME


func _ready() -> void:
	for code: String in SettingsPanel.LANGUAGES:
		language_picker.add_item(SettingsPanel.LANGUAGES[code])
		language_picker.set_item_metadata(language_picker.item_count - 1, code)
	language_picker.item_selected.connect(_select_language)
	settings_panel.locale_changed.connect(_refresh_localized_controls)
	settings_panel.locale_changed.connect(func(_locale: String) -> void: crosshair_panel.refresh_language())
	settings_panel.locale_changed.connect(func(_locale: String) -> void: map_panel.refresh_language())
	settings_panel.locale_changed.connect(func(_locale: String) -> void: sensitivity_panel.refresh_language())
	settings_panel.locale_changed.connect(func(_locale: String) -> void: rhythm_metronome.refresh_language())
	settings_panel.locale_changed.connect(func(_locale: String) -> void: history_panel.refresh_language())
	_refresh_localized_controls(TranslationServer.get_locale())

	resized.connect(_resize_shell)
	var version: String = ProjectSettings.get_setting("application/config/version", "")
	%Version.text = "Alpha" if version.is_empty() else version + "  ·  Alpha"
	var route_group := ButtonGroup.new()
	for route: StringName in MODULES:
		if route in [&"classic_aim", &"sensitivity_lab", &"map_academy", &"performance"]:
			navigation.add_child(HSeparator.new())
		var button := Button.new()
		button.theme_type_variation = &"NavigationButton"
		button.icon = load("res://assets/ascend/%s.svg" % route)
		button.accessibility_name = tr(MODULES[route])
		button.tooltip_text = MODULES[route]
		button.text = MODULES[route]
		button.alignment = HORIZONTAL_ALIGNMENT_LEFT
		button.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		button.custom_minimum_size.y = 44
		button.toggle_mode = true
		button.button_group = route_group
		button.pressed.connect(_open_route.bind(route))
		navigation.add_child(button)
		_buttons[route] = button
	dashboard.exercise_requested.connect(_open_exercise_setup)
	dashboard.quick_requested.connect(_start_dashboard_training)
	dashboard.history_requested.connect(_open_route.bind(&"performance"))
	settings_panel.locale_changed.connect(func(_locale: String) -> void: dashboard.refresh_language())
	%ClassicShortcut.pressed.connect(_open_route.bind(CLASSIC))
	classic_setup.session_requested.connect(_open_classic_session)
	crosshair_panel.practice_requested.connect(_open_crosshair_practice)
	sensitivity_panel.comparison_requested.connect(_open_comparison)
	rhythm_metronome.practice_requested.connect(_open_rhythm_session)
	rhythm_metronome.get_node("%LocalAudio").chart_requested.connect(_open_rhythm_chart)
	combat_panel.drill_requested.connect(_open_combat_session)
	_resize_shell()

	custom_aim_panel.practice_requested.connect(_open_custom_session)
	settings_panel.locale_changed.connect(func(_locale: String) -> void: custom_aim_panel.refresh_language())
	if initial_custom_exercise != null:
		custom_aim_panel.edit(initial_custom_exercise)
	_open_route(initial_route)


func _unhandled_key_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"ui_cancel") and _active_route != HOME:
		_open_route(HOME)
		get_viewport().set_input_as_handled()


func _open_route(route: StringName) -> void:
	_active_route = route
	heading.text = MODULES[route]
	dashboard.visible = route == HOME
	if dashboard.visible:
		dashboard.refresh(settings_panel.settings_directory)
	settings_panel.visible = route == &"settings"
	classic_setup.visible = route == CLASSIC
	if classic_setup.visible:
		classic_setup.open(settings_panel.settings_directory)
	history_panel.visible = route == &"performance"
	if history_panel.visible:
		history_panel.show_history(settings_panel.settings_directory)
	sensitivity_panel.visible = route == &"sensitivity_lab"
	if sensitivity_panel.visible:
		sensitivity_panel.open(settings_panel.settings_directory)
	rhythm_metronome.visible = route == &"rhythm_aim"
	if rhythm_metronome.visible:
		rhythm_metronome.get_node("%LocalAudio").open_library(settings_panel.settings_directory)
	map_panel.visible = route == &"map_academy"
	if map_panel.visible:
		map_panel.open()
	combat_panel.visible = route == &"combat_aim"

	crosshair_panel.visible = route == &"crosshair_lab"
	if crosshair_panel.visible:
		crosshair_panel.open(settings_panel.settings_directory)
	custom_aim_panel.visible = route == &"custom_aim"
	if custom_aim_panel.visible:
		custom_aim_panel.open(settings_panel.settings_directory)
	unavailable.visible = route != HOME and not crosshair_panel.visible and not custom_aim_panel.visible and not combat_panel.visible and not map_panel.visible and not settings_panel.visible and not classic_setup.visible and not history_panel.visible and not sensitivity_panel.visible and not rhythm_metronome.visible
	route_scroll.scroll_vertical = 0

	for key: StringName in _buttons:
		_buttons[key].set_pressed_no_signal(key == route)
	var button: Button = _buttons[route]
	button.grab_focus()


func _resize_shell() -> void:
	var rail := size.x < 850
	var compact := size.y < 720
	var sidebar_width := 76 if rail else (244 if size.x >= 1280 else 212)
	%Sidebar.custom_minimum_size.x = sidebar_width
	%Wordmark.visible = not rail
	%Brand.custom_minimum_size.y = 44 if compact else 60
	navigation.add_theme_constant_override("separation", 2 if compact else 4)
	for route: StringName in _buttons:
		var button := _buttons[route]
		button.text = "" if rail else MODULES[route]
		button.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER if rail else HORIZONTAL_ALIGNMENT_LEFT
		button.custom_minimum_size.y = 38 if compact else 44
	var page_margin := 12 if size.x < 1100 else 24
	%PageMargin.add_theme_constant_override("margin_left", page_margin)
	%PageMargin.add_theme_constant_override("margin_right", page_margin)
	%PageMargin.add_theme_constant_override("margin_top", 12 if compact else 16)
	dashboard.reflow(size.x - sidebar_width - 2 * page_margin - 12)



func _start_dashboard_training(exercise: String) -> void:
	var mode: int = ClassicConfig.Exercise.get(exercise.to_upper(), ClassicConfig.Exercise.GRIDSHOT)
	_open_classic_session(ClassicConfig.create(30, ClassicConfig.Difficulty.NORMAL, mode, randi()))


func _open_custom_session(config: CustomExercise) -> void:
	var arena := (load(CUSTOM_ARENA_PATH) as PackedScene).instantiate()
	arena.custom_config = config
	arena.settings_directory = settings_panel.settings_directory
	if get_tree().change_scene_to_node(arena) != OK:
		arena.free()
		custom_aim_panel.show_launch_error()


func _open_exercise_setup(exercise: String, difficulty: String, duration: int) -> void:
	_open_route(CLASSIC)
	classic_setup.select_preset(exercise, difficulty, duration)


func _open_rhythm_chart(stream: AudioStream, chart: RefCounted, track_id: String) -> void:
	_open_rhythm_session(120, stream, chart, track_id)


func _open_rhythm_session(bpm: int, stream: AudioStream = null, chart: RefCounted = null, track_id: String = "") -> void:
	var arena := (load(RHYTHM_ARENA_PATH) as PackedScene).instantiate()
	arena.bpm = bpm
	arena.imported_stream = stream
	arena.beatmap = chart
	arena.track_id = track_id
	arena.settings_directory = settings_panel.settings_directory
	if get_tree().change_scene_to_node(arena) != OK:
		arena.free()
		push_error("Could not open Rhythm Aim.")


func _open_comparison(plan: Comparison) -> void:
	var arena := (load(ARENA_PATH) as PackedScene).instantiate()
	arena.comparison = plan
	arena.classic_config = ClassicConfig.create(Comparison.SECONDS, ClassicConfig.Difficulty.NORMAL, ClassicConfig.Exercise.BASIC, plan.seed_value)
	arena.settings_directory = settings_panel.settings_directory
	if get_tree().change_scene_to_node(arena) != OK:
		arena.free()
		sensitivity_panel.show_comparison_error()


func _open_combat_session(mode: int, difficulty: int) -> void:
	var arena := (load(COMBAT_ARENA_PATH) as PackedScene).instantiate()
	arena.combat_mode = mode
	var exercise := ClassicConfig.Exercise.TRACKING if mode == arena.HEAD_TRACKING else ClassicConfig.Exercise.BASIC
	arena.classic_config = ClassicConfig.create(30, difficulty, exercise)
	arena.settings_directory = settings_panel.settings_directory
	if get_tree().change_scene_to_node(arena) != OK:
		arena.free()
		push_error("Could not open Combat Aim.")

func _open_crosshair_practice() -> void:
	var arena := (load(ARENA_PATH) as PackedScene).instantiate()
	arena.settings_directory = settings_panel.settings_directory
	arena.return_route = &"crosshair_lab"
	if get_tree().change_scene_to_node(arena) != OK:
		arena.free()
		crosshair_panel.message.text = "CLASSIC_LAUNCH_ERROR"


func _open_classic_session(config: ClassicConfig) -> void:
	var arena := (load(ARENA_PATH) as PackedScene).instantiate()
	arena.classic_config = config
	arena.settings_directory = settings_panel.settings_directory
	if get_tree().change_scene_to_node(arena) != OK:
		arena.free()
		classic_setup.show_launch_error()


func _select_language(index: int) -> void:
	var locale: String = language_picker.get_item_metadata(index)
	if not settings_panel.set_locale_preference(locale):
		_refresh_localized_controls(TranslationServer.get_locale())
		language_picker.tooltip_text = tr(&"SET_SAVE_ERROR")


func _refresh_localized_controls(locale: String) -> void:
	for route: StringName in _buttons:
		_buttons[route].accessibility_name = tr(MODULES[route])
	classic_setup.refresh_language()
	for index: int in language_picker.item_count:
		if language_picker.get_item_metadata(index) == locale:
			language_picker.select(index)
			break
	language_picker.accessibility_name = tr(&"LANGUAGE_LABEL")
	language_picker.tooltip_text = language_picker.accessibility_name
