extends RefCounted

const Store = preload("res://storage/settings_store.gd")
const GRAPHICS_MODES: Array[Viewport.MSAA] = [
	Viewport.MSAA_DISABLED,
	Viewport.MSAA_2X,
	Viewport.MSAA_4X,
]


static func apply(preferences: Dictionary, viewport: Viewport) -> void:
	Engine.max_fps = mini(preferences.max_fps, 2_147_483_647)
	viewport.msaa_3d = GRAPHICS_MODES[preferences.graphics_quality]
	var volume: float = preferences.master_volume
	var master := AudioServer.get_bus_index("Master")
	AudioServer.set_bus_volume_db(master, linear_to_db(maxf(volume, 0.0001)))
	AudioServer.set_bus_mute(master, volume == 0.0)

	apply_controls(preferences.controls)


static func apply_controls(controls: Dictionary) -> void:
	for action: String in Store.DEFAULT_CONTROLS:
		if not InputMap.has_action(action):
			InputMap.add_action(action)
		InputMap.action_erase_events(action)
		var binding: int = controls[action]
		if binding < 0:
			var mouse := InputEventMouseButton.new()
			mouse.button_index = -binding as MouseButton
			InputMap.action_add_event(action, mouse)
		else:
			var key := InputEventKey.new()
			key.physical_keycode = binding as Key
			InputMap.action_add_event(action, key)


static func apply_video(window: Window, preferences: Dictionary) -> void:
	var resolution := Vector2i(preferences.resolution[0], preferences.resolution[1])
	if preferences.fullscreen:
		window.content_scale_mode = Window.CONTENT_SCALE_MODE_VIEWPORT
		window.content_scale_size = resolution
		window.mode = Window.MODE_FULLSCREEN
		return

	window.mode = Window.MODE_WINDOWED
	window.content_scale_mode = Window.CONTENT_SCALE_MODE_DISABLED
	window.content_scale_size = Vector2i.ZERO
	var usable := DisplayServer.screen_get_usable_rect(window.current_screen)
	if usable.has_area():
		resolution = resolution.min(usable.size)
		window.position = window.position.clamp(usable.position, usable.end - resolution)
	window.size = resolution


static func capture_video(window: Window) -> Dictionary:
	return {
		"mode": window.mode,
		"size": window.size,
		"position": window.position,
		"scale_mode": window.content_scale_mode,
		"scale_size": window.content_scale_size,
	}


static func restore_video(window: Window, previous: Dictionary) -> void:
	window.mode = Window.MODE_WINDOWED
	window.content_scale_mode = previous.scale_mode
	window.content_scale_size = previous.scale_size
	window.size = previous.size
	window.position = previous.position
	window.mode = previous.mode
