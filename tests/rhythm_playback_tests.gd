extends RefCounted

const Grid = preload("res://audio/metronome_grid.gd")
const PlaybackClock = preload("res://audio/rhythm_playback_clock.gd")
const Arena = preload("res://training/aim/arena/rhythm_arena.gd")
const Target = preload("res://training/aim/targets/training_target.gd")
const Main = preload("res://app/main.tscn")
const Session = preload("res://training/aim/session/session_clock.gd")


static func verify_clock() -> bool:
	var clock := PlaybackClock.new(Grid.new(120), 30_000_000)
	clock.observe(0.005, 0.001, 0.010)
	var passed := clock.current_beat() == -1
	clock.observe(0.500, 0.005, 0.005)
	passed = passed and clock.current_beat() == 1
	clock.observe(0.490, 0.0, 0.005)
	passed = passed and clock.current_beat() == 1
	clock.offset_usec = 100_000
	passed = passed and clock.current_beat() == 0
	clock.seek(3_200_000)
	passed = passed and clock.current_beat() == -1
	clock.observe(3.200, 0.002, 0.001)
	passed = passed and clock.current_beat() == 6
	clock.seek(0)
	clock.offset_usec = 0
	clock.observe(0.0, 0.0, 0.0)
	return passed and clock.current_beat() == 0


static func verify_practice(tree: SceneTree, directory: String) -> bool:
	var main := Main.instantiate()
	main.get_node("%SettingsPanel").settings_directory = directory
	tree.root.add_child(main)
	main._open_route(&"rhythm_aim")
	var panel := main.get_node("%RhythmMetronome")
	await tree.process_frame
	# The real entry signal delegates scene changes to the main controller.
	(panel.get_node("%Practice") as Button).pressed.emit()
	await tree.scene_changed
	var arena := tree.current_scene as Arena
	var seconds := [0.0]
	arena.playback_time_source = func() -> float: return seconds[0]
	var passed: bool = arena.session.state == Session.State.PAUSED and arena.bpm == 120
	arena.resume_session()
	arena._physics_process(0.0)
	var first := arena.target_pool.get_child(0) as Target
	passed = passed and first.is_active() and arena._last_beat == 0
	seconds[0] = 0.5
	arena._physics_process(0.0)
	passed = passed and arena._last_beat == 1
	passed = passed and first.position.is_equal_approx(arena.target_positions.get_child(1).position)
	arena.pause_session()
	seconds[0] = 2.0
	arena._physics_process(0.0)
	passed = passed and arena._last_beat == 1 and not arena._audio.playing
	arena._seek.get_line_edit().text = "3.2"
	arena._seek_button.pressed.emit()
	passed = passed and not first.is_active() and absf(arena._seek.value - 3.2) < 0.01
	arena._offset.value = 250.0
	seconds[0] = 3.2
	arena.resume_session()
	arena._physics_process(0.0)
	passed = passed and arena._last_beat == 5
	passed = passed and first.is_active() and first.position.is_equal_approx(arena.target_positions.get_child(2).position)
	arena.restart_session()
	passed = passed and not first.is_active() and arena.session.state == Session.State.PAUSED
	arena._offset.value = 0.0
	seconds[0] = 0.0
	arena.resume_session()
	arena._physics_process(0.0)
	passed = passed and arena._last_beat == 0 and first.is_active()
	arena.pause_session()
	await tree.create_timer(0.15).timeout
	tree.unload_current_scene()
	main.queue_free()
	await tree.process_frame
	return passed
