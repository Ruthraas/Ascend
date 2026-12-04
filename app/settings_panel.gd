extends VBoxContainer

const Form = preload("res://ui/form_sections.gd")

signal locale_changed(locale: String)

const Settings = preload("res://storage/settings_store.gd")
const Profile = preload("res://games/game_profile.gd")
const GameSettings = preload("res://storage/game_settings_store.gd")
const Runtime = preload("res://app/settings_runtime.gd")

const LANGUAGES: Dictionary[String, String] = {
	"pt_BR": "Português (Brasil)",
	"en": "English",
}
const RESOLUTIONS: Array[Vector2i] = [
	Vector2i(960, 540), Vector2i(1152, 648), Vector2i(1280, 720),
	Vector2i(1600, 900), Vector2i(1920, 1080), Vector2i(2560, 1440),
]
const CONTROL_LABELS: Dictionary[String, StringName] = {
	"move_forward": &"SET_FORWARD",
	"move_backward": &"SET_BACKWARD",
	"move_left": &"SET_LEFT",
	"move_right": &"SET_RIGHT",
	"jump": &"SET_JUMP",
	"fire": &"SET_FIRE",
}
const BINDING_LABELS: Dictionary[int, String] = {
	KEY_UP: "SET_ARROW_UP", KEY_DOWN: "SET_ARROW_DOWN",
	KEY_LEFT: "SET_ARROW_LEFT", KEY_RIGHT: "SET_ARROW_RIGHT",
	KEY_SPACE: "SET_SPACE",
	-MOUSE_BUTTON_LEFT: "SET_MOUSE_LEFT", -MOUSE_BUTTON_RIGHT: "SET_MOUSE_RIGHT",
	-MOUSE_BUTTON_MIDDLE: "SET_MOUSE_MIDDLE",
}

var settings_directory: String = "user://"
var _store: Settings
var _game_store: GameSettings
var _global: Dictionary
var _system_locale: String
var _pending: Dictionary
var _before_video: Dictionary

var _sensitivity: SpinBox
var _dpi: SpinBox
var _fov: SpinBox
var _resolution: OptionButton
var _quality: OptionButton
var _language: OptionButton
var _fullscreen: CheckBox
var _reduced_motion: CheckBox
var _fps: SpinBox
var _volume: SpinBox
var _controls: Dictionary[String, OptionButton] = {}
var _field_labels: Dictionary[Control, StringName] = {}

@onready var _aim: VBoxContainer = $Aim
@onready var _game_status: Label = $Aim/GameStatus
@onready var _video: VBoxContainer = $Video
@onready var _input: VBoxContainer = $Input
@onready var _audio: VBoxContainer = $Audio
@onready var _locale: VBoxContainer = $Locale
@onready var _accessibility: VBoxContainer = $Accessibility
@onready var _status: Label = $Status
@onready var _confirmation: ConfirmationDialog = $VideoConfirmation
@onready var _video_timer: Timer = $VideoTimer


func _ready() -> void:
	_store = Settings.new(settings_directory.path_join("settings.json"))
	_global = _store.load_settings()
	var starting_locale := TranslationServer.get_locale()
	_system_locale = "pt_BR" if starting_locale.get_slice("_", 0) == "pt" else "en"

	var profile := Profile.load_profile()
	if profile == null:
		_game_status.text = "SET_PROFILE_MISSING"
	else:
		_game_store = profile.settings_store(settings_directory)
		_build_aim(profile.display_name)

	_build_global_fields()
	_sync_video_fields()
	_layout_settings()
	_select_option(_language, _global.locale)
	_confirmation.confirmed.connect(_finish_video.bind(true))
	_confirmation.canceled.connect(_finish_video.bind(false))
	_video_timer.timeout.connect(_finish_video.bind(false))
	Runtime.apply_video(get_window(), _global)
	_apply_global()


func _layout_settings() -> void:
	var row := Form.pair(self, 690.0)
	move_child(row, 0)
	var left := VBoxContainer.new()
	left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left.add_theme_constant_override("separation", 16)
	row.add_child(left)
	var right := VBoxContainer.new()
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right.add_theme_constant_override("separation", 16)
	row.add_child(right)
	_aim.reparent(Form.card(left, "SET_AIM"))
	_video.reparent(Form.card(left, "SET_VIDEO"))
	_audio.reparent(Form.card(left, "SET_AUDIO"))
	_input.reparent(Form.card(right, "SET_CONTROLS"))
	_locale.reparent(Form.card(right, "SET_GENERAL"))
	_accessibility.reparent(Form.card(right, "SET_ACCESSIBILITY"))
	if _aim.has_node("SaveAim"):
		Form.action(_aim.get_node("SaveAim"))
	Form.action($SaveSettings, true)


func set_locale_preference(locale: String) -> bool:
	var draft := _global.duplicate(true)
	draft.locale = locale
	var saved := _commit_global(draft)
	_select_option(_language, _global.locale)
	return saved


func _build_aim(game_name: String) -> void:
	var preferences := _game_store.load_settings()
	_game_status.text = game_name
	_sensitivity = _number_field(_aim, "Sensitivity", &"SET_SENSITIVITY", 0.0001, 10.0, 0.0001, preferences.sensitivity, true)
	_dpi = _number_field(_aim, "DPI", &"SET_DPI", 1.0, 32_000.0, 1.0, preferences.dpi, true)
	_fov = _number_field(_aim, "FieldOfView", &"SET_FOV", GameSettings.MIN_HORIZONTAL_FOV, GameSettings.MAX_HORIZONTAL_FOV, 0.1, preferences.horizontal_fov_degrees)
	var game_status := _label(&"")
	game_status.name = "AimStatus"
	_add_action(_aim, "SaveAim", &"SET_SAVE_AIM", _save_aim.bind(game_status))
	_aim.add_child(game_status)


func _build_global_fields() -> void:
	_resolution = _picker(_video, "Resolution", &"SET_RESOLUTION")
	for resolution: Vector2i in RESOLUTIONS:
		_add_resolution(resolution)
	_fullscreen = _checkbox(_video, "Fullscreen", &"SET_FULLSCREEN", _global.fullscreen)
	_fps = _number_field(_video, "FPS", &"SET_FPS", 0, 2_147_483_647.0, 1, _global.max_fps)
	_quality = _picker(_video, "Graphics", &"SET_GRAPHICS")
	_add_option(_quality, "SET_GRAPHICS_LOW", 0)
	_add_option(_quality, "SET_GRAPHICS_MEDIUM", 1)
	_add_option(_quality, "SET_GRAPHICS_HIGH", 2)
	_select_option(_quality, _global.graphics_quality)
	_volume = _number_field(_audio, "Volume", &"SET_VOLUME", 0, 100, 1, _global.master_volume * 100.0)

	var codes := Settings.binding_codes()
	for action: String in Settings.DEFAULT_CONTROLS:
		var picker := _picker(_input, action, CONTROL_LABELS[action])
		for code: int in codes:
			var label: String = BINDING_LABELS[code] if BINDING_LABELS.has(code) else OS.get_keycode_string(code as Key)
			_add_option(picker, label, code)
		_select_option(picker, _global.controls[action])
		_controls[action] = picker

	_language = _picker(_locale, "Language", &"LANGUAGE_LABEL")
	_add_option(_language, "SET_SYSTEM_LANGUAGE", "")
	for code: String in LANGUAGES:
		_add_option(_language, LANGUAGES[code], code)
	_reduced_motion = _checkbox(_accessibility, "ReducedMotion", &"SET_REDUCED_MOTION", _global.reduced_motion)
	_add_action(self, "SaveSettings", &"SET_APPLY", _save_global)
	move_child(_status, $SaveSettings.get_index())


func _save_aim(game_status: Label) -> void:
	var error := _game_store.save_settings({
		"sensitivity": _sensitivity.value,
		"dpi": int(_dpi.value),
		"horizontal_fov_degrees": _fov.value,
	})
	game_status.text = "SET_SAVED" if error == OK else "SET_SAVE_ERROR"


func _save_global() -> void:
	var bindings: Dictionary = {}
	for action: String in _controls:
		bindings[action] = _selected_value(_controls[action])
	if Settings.normalize_controls(bindings).is_empty():
		_status.text = "SET_BINDING_CONFLICT"
		return
	var resolution: Vector2i = _selected_value(_resolution)
	var draft := {
		"resolution": [resolution.x, resolution.y],
		"fullscreen": _fullscreen.button_pressed,
		"max_fps": int(_fps.value),
		"graphics_quality": _selected_value(_quality),
		"master_volume": _volume.value / 100.0,
		"locale": _selected_value(_language),
		"reduced_motion": _reduced_motion.button_pressed,
		"controls": bindings,
	}
	if draft.resolution != _global.resolution or draft.fullscreen != _global.fullscreen:
		_preview_video(draft)
	else:
		_commit_global(draft)


func _preview_video(draft: Dictionary) -> void:
	_pending = draft
	_before_video = Runtime.capture_video(get_window())
	Runtime.apply_video(get_window(), draft)
	_confirmation.title = tr(&"SET_VIDEO_TITLE")
	_confirmation.dialog_text = tr(&"SET_VIDEO_CONFIRM")
	_confirmation.ok_button_text = tr(&"SET_VIDEO_KEEP")
	_confirmation.cancel_button_text = tr(&"SET_VIDEO_REVERT")
	_confirmation.popup_centered()
	_video_timer.start()


func _finish_video(keep: bool) -> void:
	if _pending.is_empty():
		return
	_video_timer.stop()
	_confirmation.hide()
	if not keep or not _commit_global(_pending):
		Runtime.restore_video(get_window(), _before_video)
		_sync_video_fields()
		if not keep:
			_status.text = "SET_VIDEO_RESTORED"
	_pending = {}
	_before_video = {}
	$SaveSettings.grab_focus()


func _sync_video_fields() -> void:
	var resolution := Vector2i(_global.resolution[0], _global.resolution[1])
	if not _select_option(_resolution, resolution):
		_add_resolution(resolution)
		_select_option(_resolution, resolution)
	_fullscreen.set_pressed_no_signal(_global.fullscreen)


func _commit_global(preferences: Dictionary) -> bool:
	var error := _store.save_settings(preferences)
	if error != OK:
		_status.text = "SET_SAVE_ERROR"
		return false
	_global = preferences
	_apply_global()
	_status.text = "SET_SAVED"
	return true


func _apply_global() -> void:
	Runtime.apply(_global, get_viewport())
	var locale: String = _global.locale if not _global.locale.is_empty() else _system_locale
	TranslationServer.set_locale(locale)
	for control: Control in _field_labels:
		control.accessibility_name = tr(_field_labels[control])
	locale_changed.emit(locale)


func _add_resolution(size: Vector2i) -> void:
	_add_option(_resolution, "%d × %d" % [size.x, size.y], size)


func _picker(container: VBoxContainer, node_name: String, key: StringName) -> OptionButton:
	var picker := OptionButton.new()
	picker.fit_to_longest_item = false
	picker.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_add_field(container, picker, node_name, key)
	return picker


func _number_field(container: VBoxContainer, node_name: String, key: StringName, low: float, high: float, step: float, initial: float, allow_greater: bool = false) -> SpinBox:
	var number := SpinBox.new()
	number.min_value = low
	number.max_value = high
	number.step = step
	number.allow_greater = allow_greater
	number.value = initial
	_add_field(container, number, node_name, key)
	return number


func _add_field(container: VBoxContainer, control: Control, node_name: String, key: StringName) -> void:
	var label := _label(key)
	container.add_child(label)
	control.name = node_name
	_field_labels[control] = key
	control.custom_minimum_size.y = 40.0
	container.add_child(control)


func _checkbox(container: VBoxContainer, node_name: String, key: StringName, enabled: bool) -> CheckBox:
	var checkbox := CheckBox.new()
	checkbox.name = node_name
	checkbox.text = key
	checkbox.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	checkbox.custom_minimum_size.y = 40.0
	checkbox.button_pressed = enabled
	container.add_child(checkbox)
	return checkbox


func _add_action(container: VBoxContainer, node_name: String, key: StringName, handler: Callable) -> void:
	var button := Button.new()
	button.name = node_name
	button.text = key
	button.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	button.custom_minimum_size.y = 44.0
	button.pressed.connect(handler)
	container.add_child(button)


func _label(key: StringName) -> Label:
	var label := Label.new()
	label.text = key
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return label


func _add_option(picker: OptionButton, label: String, value: Variant) -> void:
	picker.add_item(label)
	picker.set_item_metadata(picker.item_count - 1, value)


func _selected_value(picker: OptionButton) -> Variant:
	return picker.get_item_metadata(picker.selected)


func _select_option(picker: OptionButton, value: Variant) -> bool:
	for index: int in picker.item_count:
		if picker.get_item_metadata(index) == value:
			picker.select(index)
			return true
	return false
