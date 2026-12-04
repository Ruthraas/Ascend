extends RefCounted

const Grid = preload("res://audio/metronome_grid.gd")
const Main = preload("res://app/main.tscn")
const Clock = preload("res://training/aim/session/session_clock.gd")


static func verify_grid() -> bool:
	if Grid.supports(29) or not Grid.supports(30) or not Grid.supports(300) or Grid.supports(301):
		return false
	for rate: int in [30, 73, 119, 137, 300]:
		var grid := Grid.new(rate)
		if grid.beat_usec(0) != 0 or grid.beat_at(-1) != -1:
			return false
		for index: int in [1, 2, rate, rate * 30 + 1, rate * 60]:
			var expected := float(index) * 60_000_000 / rate
			var actual := grid.beat_usec(index)
			if actual < expected or actual - expected >= 1.0:
				return false
			if grid.beat_at(actual - 1) != index - 1 or grid.beat_at(actual) != index:
				return false
	return true


static func verify_panel(tree: SceneTree, directory: String) -> bool:
	var main := Main.instantiate()
	main.get_node("%SettingsPanel").settings_directory = directory
	tree.root.add_child(main)
	main._open_route(&"rhythm_aim")
	var panel := main.get_node("%RhythmMetronome")
	var pulses: Array[Vector2i] = []
	panel.beat_pulsed.connect(func(index: int, usec: int) -> void: pulses.append(Vector2i(index, usec)))
	var clock := [0]
	panel._clock = Clock.new(func() -> int: return clock[0])
	panel.bpm.get_line_edit().text = "120"
	panel.toggle.pressed.emit()
	clock[0] = 1_500_010
	panel._process(0.0)
	panel._process(0.0)
	var passed: bool = panel.is_visible_in_tree() and not main.unavailable.visible and not panel.bpm.editable
	passed = passed and pulses == [Vector2i(0, 0), Vector2i(3, 1_500_000)]
	passed = passed and panel.player.stream.get_length() > 0.0
	main._open_route(&"dashboard")
	passed = passed and not panel.is_processing() and not panel.player.playing and panel.bpm.editable
	main._open_route(&"rhythm_aim")
	panel.toggle.pressed.emit()
	passed = passed and pulses.size() == 3 and pulses.back() == Vector2i(0, 0)
	panel.toggle.pressed.emit()
	passed = passed and not panel.is_processing() and not panel.player.playing
	await tree.create_timer(0.15).timeout
	main.queue_free()
	await tree.process_frame
	return passed
