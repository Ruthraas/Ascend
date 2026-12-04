extends RefCounted

const Exposure = preload("res://training/combat/peek_exposure.gd")
const Config = preload("res://training/classic/classic_session_config.gd")
const ARENA: PackedScene = preload("res://training/combat/combat_arena.tscn")


static func verify_peek(tree: SceneTree, directory: String) -> bool:
	var replay := Exposure.new()
	replay.observe(100, false)
	var passed := not replay.accepts(Exposure.PEEK, 100, 0.0, 0.0)
	replay.observe(1_000, true)
	replay.observe(100_000, true)
	passed = passed and replay.accepts(Exposure.JIGGLE, 351_000, 1.65, 0.0)
	passed = passed and not replay.accepts(Exposure.JIGGLE, 351_001, 1.65, 0.0)
	passed = passed and replay.accepts(Exposure.WIDE, 101_000, 2.0, 2.5)
	passed = passed and not replay.accepts(Exposure.WIDE, 101_000, 1.9, 2.5)
	replay.observe(200_000, false)
	passed = passed and replay.total_usec == 199_000
	var arena := ARENA.instantiate()
	arena.combat_mode = Exposure.PEEK
	arena.settings_directory = directory
	arena.classic_config = Config.create(30, Config.Difficulty.NORMAL)
	tree.root.add_child(arena)
	await tree.physics_frame
	await tree.physics_frame
	passed = passed and absf(arena.player.position.x) < 0.001 and not arena._has_line_of_sight()
	arena.player.position.x = 1.4
	await tree.physics_frame
	await tree.physics_frame
	passed = passed and arena._has_line_of_sight() and arena._exposure.total_usec > 0
	arena.restart_session()
	passed = passed and absf(arena.player.position.x) < 0.001 and arena._exposure.total_usec == 0
	arena.queue_free()
	await tree.process_frame
	return passed
