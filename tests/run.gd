extends SceneTree

const Settings = preload("res://storage/settings_store.gd")
const Profile = preload("res://games/game_profile.gd")
const ArenaTests = preload("res://tests/arena_tests.gd")
const CameraTests = preload("res://tests/fps_camera_tests.gd")
const CombatDuelTests = preload("res://tests/combat_duel_tests.gd")
const CombatTriggerTests = preload("res://tests/combat_trigger_tests.gd")
const CombatReferenceTests = preload("res://tests/combat_reference_tests.gd")
const CombatPeekTests = preload("res://tests/combat_peek_tests.gd")
const CombatMovementTests = preload("res://tests/combat_movement_tests.gd")
const MovementTests = preload("res://tests/fps_movement_tests.gd")
const ShotTests = preload("res://tests/shot_tests.gd")
const TargetPoolTests = preload("res://tests/target_pool_tests.gd")
const SessionTests = preload("res://tests/session_tests.gd")
const AimMetricsTests = preload("res://tests/aim_metrics_tests.gd")
const CustomPresetTests = preload("res://tests/custom_preset_tests.gd")
const CustomAimTests = preload("res://tests/custom_aim_tests.gd")
const ClassicTests = preload("res://tests/classic_session_tests.gd")
const MicroshotTests = preload("res://tests/microshot_tests.gd")
const TrackingTests = preload("res://tests/tracking_tests.gd")
const AnalysisTests = preload("res://tests/sensitivity_analysis_tests.gd")
const MapViewTests = preload("res://tests/map_view_tests.gd")
const RhythmLibraryTests = preload("res://tests/rhythm_library_tests.gd")
const RhythmScoreTests = preload("res://tests/rhythm_score_tests.gd")
const BeatmapTests = preload("res://tests/rhythm_beatmap_tests.gd")
const BeatAnalysisTests = preload("res://tests/local_beat_analysis_tests.gd")
const LocalAudioTests = preload("res://tests/local_audio_tests.gd")
const ComparisonTests = preload("res://tests/sensitivity_comparison_tests.gd")
const SensitivityTests = preload("res://tests/sensitivity_calculator_tests.gd")
const DashboardTests = preload("res://tests/dashboard_tests.gd")
const HistoryPanelTests = preload("res://tests/history_panel_tests.gd")
const SessionHistoryTests = preload("res://tests/session_history_tests.gd")
const MetronomeTests = preload("res://tests/metronome_tests.gd")
const RhythmPlaybackTests = preload("res://tests/rhythm_playback_tests.gd")
const CrosshairTests = preload("res://tests/crosshair_tests.gd")
const GridshotTests = preload("res://tests/gridshot_tests.gd")
const FIXTURES: String = "res://tests/fixtures"
const PROFILES: String = FIXTURES + "/profiles"


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var scratch := DirAccess.create_temp("ascend-tests")
	if scratch == null:
		printerr("FAIL: could not create a temporary test directory.")
		quit(1)
		return

	var directory := scratch.get_current_dir()
	var cases: Dictionary[String, Callable] = {
		"crosshair/geometry-scale-and-contrast": CrosshairTests.verify_geometry,
		"crosshair/preset-round-trip-and-practice": CrosshairTests.verify_practice.bind(self, directory),
		"settings/defaults": _defaults.bind(directory),
		"settings/round-trip": _round_trip.bind(directory),
		"settings/recovery": _recovery.bind(directory),
		"settings/migration": _migration.bind(directory),
		"settings/newer-version": _newer_version.bind(directory),
		"profiles/valid": _valid_profile,
		"profiles/rejected": _rejected_profiles,
		"profiles/independent-preferences": _independent_preferences.bind(directory),
		"arena/entries-and-boundaries": ArenaTests.verify.bind(self),
		"camera/mouse-replay-at-30-60-144-fps": CameraTests.verify.bind(self),
		"camera/profile-preferences-and-horizontal-fov": CameraTests.verify_profile_preview.bind(self, directory),
		"camera/legacy-fov-preferences": CameraTests.verify_legacy_fov.bind(directory),
		"movement/replay-at-30-60-144-fps": MovementTests.verify_replay.bind(self),
		"movement/jump-and-landing": MovementTests.verify_jump.bind(self),
		"combat/movement-windows": CombatMovementTests.verify_windows,
		"combat/menu-and-invalid-shot": CombatMovementTests.verify_route.bind(self, directory),
		"combat/peek-occlusion-and-exposure": CombatPeekTests.verify_peek.bind(self, directory),
		"combat/head-reference-angles": CombatReferenceTests.verify_reference,
		"combat/trigger-cadence": CombatTriggerTests.verify_cadence,
		"combat/bot-duel-occlusion-and-reset": CombatDuelTests.verify_duel,
		"combat/bot-duel-launch-from-catalog": CombatDuelTests.verify_catalog_launch.bind(self, directory),
		"shots/range-occlusion-and-deduplication": ShotTests.verify.bind(self, directory),
		"targets/spawn-expiration-and-reuse": TargetPoolTests.verify_pool.bind(self),
		"targets/preview-hit-and-respawn": TargetPoolTests.verify_preview.bind(self, directory),
		"session/monotonic-clock-and-single-finish": SessionTests.verify_clock,
		"session/pause-and-repeated-restart": SessionTests.verify_preview.bind(self, directory),
		"metrics/empty-session-and-known-replay": AimMetricsTests.verify_replay.bind(self),
		"metrics/press-timestamps-and-restart": AimMetricsTests.verify_preview.bind(self, directory),
		"custom-aim/limits-and-invalid-fields": CustomAimTests.verify_limits,
		"custom-aim/preset-file-round-trip": CustomPresetTests.verify_files.bind(directory),
		"custom-aim/preset-editor-controls": CustomPresetTests.verify_editor.bind(self, directory),
		"custom-aim/editor-and-runtime-parameters": CustomAimTests.verify_session.bind(self, directory),
		"classic/config-validation-and-score": ClassicTests.verify_config_and_score,
		"classic/menu-to-scored-session": ClassicTests.verify_menu_session.bind(self, directory),
		"gridshot/full-grid-and-seeded-order": GridshotTests.verify_full_grid.bind(self),
		"gridshot/scored-hit-replenish-and-finish": GridshotTests.verify_session.bind(self, directory),
		"microshot/seed-angle-and-bounds": MicroshotTests.verify_pattern.bind(self, directory),
		"microshot/menu-to-scored-session": ClassicTests.verify_microshot_menu.bind(self, directory),
		"tracking/replay-at-30-60-144-fps": TrackingTests.verify_replay.bind(self),
		"tracking/menu-pause-and-results": TrackingTests.verify_menu.bind(self, directory),
		"history/migrate-retry-and-partial-write": SessionHistoryTests.verify_store.bind(directory),
		"history/filters-order-and-personal-bests": HistoryPanelTests.verify_history.bind(self, directory),
		"history/chart-units-and-gaps": HistoryPanelTests.verify_series,
		"dashboard/routine-recommendation-and-shortcut": DashboardTests.verify_dashboard.bind(self, directory),
		"sensitivity/conversion-and-invalid-input": SensitivityTests.verify_math,
		"sensitivity/menu-calculator": SensitivityTests.verify_panel.bind(self, directory),
		"sensitivity/comparison-order": ComparisonTests.verify_order,
		"rhythm/local-audio-formats-and-preview": LocalAudioTests.verify_audio.bind(self, directory),
		"rhythm/beat-analysis-silence-and-variable-tempo": BeatAnalysisTests.verify_beats.bind(self),
		"rhythm/beatmap-round-trip-and-difficulty": BeatmapTests.verify_chart,
		"rhythm/timing-score-combo-and-records": RhythmScoreTests.verify_score,
		"rhythm/library-reopen-move-replace-and-cancel": RhythmLibraryTests.verify_library.bind(self, directory),
		"sensitivity/signed-errors-and-range": AnalysisTests.verify_analysis,
		"maps/schema-and-transform": MapViewTests.verify_schema_and_view,
		"maps/menu-selection-and-zoom": MapViewTests.verify_panel.bind(self, directory),
		"sensitivity/comparison-restart-and-cancel": ComparisonTests.verify_flow.bind(self, directory),
		"rhythm/metronome-bpm-bounds-and-hour-long-grid": MetronomeTests.verify_grid,
		"rhythm/metronome-controls-and-restart": MetronomeTests.verify_panel.bind(self, directory),
		"rhythm/audible-clock-latency-and-offset": RhythmPlaybackTests.verify_clock,
		"rhythm/playback-targets-pause-seek-restart": RhythmPlaybackTests.verify_practice.bind(self, directory),
	}
	var failures := 0
	for name: String in cases:
		var result: Variant = await cases[name].call()
		if result == true:
			print("PASS ", name)
		else:
			printerr("FAIL ", name)
			failures += 1

	print("%d passed, %d failed." % [cases.size() - failures, failures])
	scratch = null
	quit(0 if failures == 0 else 1)


func _defaults(directory: String) -> bool:
	var store := Settings.new(directory.path_join("absent.json"))
	var initial := store.load_settings()
	if initial != Settings.DEFAULTS:
		return false
	initial["max_fps"] = 45
	return store.load_settings() == Settings.DEFAULTS


func _round_trip(directory: String) -> bool:
	var path := directory.path_join("round-trip.json")
	var store := Settings.new(path)
	if store.save_settings({"locale": "pt_BR", "fullscreen": true, "max_fps": 144}) != OK:
		return false
	if store.save_settings({"max_fps": 1.5}) != ERR_INVALID_PARAMETER:
		return false
	var saved := Settings.new(path).load_settings()
	return saved.locale == "pt_BR" and saved.fullscreen and saved.max_fps == 144


func _recovery(directory: String) -> bool:
	var path := directory.path_join("recovery.json")
	var store := Settings.new(path)
	if store.save_settings({"max_fps": 60}) != OK or store.save_settings({"max_fps": 144}) != OK:
		return false
	if not _write_fixture(path + ".interrupted.tmp", '{"version":1,"preferences":{"max_fps":999}}'):
		return false
	if store.load_settings().max_fps != 144:
		return false
	if not _write_fixture(path, '{"preferences":'):
		return false
	if store.load_settings().max_fps != 60:
		return false
	if not _write_fixture(path + ".bak", "[]"):
		return false
	return store.load_settings() == Settings.DEFAULTS


func _migration(directory: String) -> bool:
	var path := directory.path_join("migration.json")
	if DirAccess.copy_absolute(FIXTURES.path_join("settings_v0.json"), path) != OK:
		return false
	var store := Settings.new(path)
	var migrated := store.load_settings()
	if migrated.locale != "pt_BR" or migrated.max_fps != 120 or migrated.master_volume != 1.0:
		return false
	if store.save_settings(migrated) != OK:
		return false
	var document: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	return (
		document is Dictionary
		and document.get("version") == Settings.SCHEMA_VERSION
		and document.get("preferences") is Dictionary
		and Settings.new(path).load_settings() == migrated
	)


func _newer_version(directory: String) -> bool:
	var path := directory.path_join("newer.json")
	var newer := JSON.stringify({"version": Settings.SCHEMA_VERSION + 1, "preferences": {}})
	if not _write_fixture(path, newer):
		return false
	var store := Settings.new(path)
	return (
		store.save_settings({"max_fps": 144}) == ERR_UNAVAILABLE
		and FileAccess.get_file_as_string(path) == newer
	)


func _valid_profile() -> bool:
	var profile := Profile.load_profile()
	return (
		profile != null
		and profile.id == "valorant"
		and profile.display_name == "VALORANT"
		and is_equal_approx(profile.yaw_degrees_per_count, 0.06996)
		and profile.default_preferences.dpi == 800
	)


func _rejected_profiles() -> bool:
	return (
		FileAccess.file_exists(PROFILES.path_join("unsupported.json"))
		and Profile.load_profile("unsupported", PROFILES) == null
		and Profile.load_profile("missing", PROFILES) == null
		and Profile.load_profile("../fixtures", PROFILES) == null
	)


func _independent_preferences(directory: String) -> bool:
	var first := Profile.load_profile()
	var second := Profile.load_profile("fixture", PROFILES)
	if first == null or second == null:
		return false
	var first_store := first.settings_store(directory)
	var second_store := second.settings_store(directory)
	if first_store.save_settings({"dpi": 400, "sensitivity": 0.25}) != OK:
		return false
	if second_store.save_settings({"dpi": 1600, "sensitivity": 0.75}) != OK:
		return false
	var first_saved := first.settings_store(directory).load_settings()
	var second_saved := second.settings_store(directory).load_settings()
	return (
		first_saved.dpi == 400 and first_saved.sensitivity == 0.25
		and second_saved.dpi == 1600 and second_saved.sensitivity == 0.75
		and second_saved.horizontal_fov_degrees == second.default_preferences.horizontal_fov_degrees
	)


func _write_fixture(path: String, contents: String) -> bool:
	var file := FileAccess.open(path, FileAccess.WRITE)
	if file == null:
		return false
	var written := file.store_string(contents)
	file.close()
	return written
