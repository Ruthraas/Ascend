extends RefCounted

const Analysis = preload("res://audio/local_beat_analysis.gd")
const PANEL: PackedScene = preload("res://app/local_audio_panel.tscn")


static func verify_beats(tree: SceneTree) -> bool:
	var rate := int(AudioServer.get_mix_rate())
	var silent := Analysis.analyze(_wave(rate, []), rate)
	var fixed: Array[float] = [0.23, 0.73, 1.23, 1.73, 2.23, 2.73, 3.23, 3.73]
	var changing: Array[float] = [0.23, 0.73, 1.23, 1.73, 2.23, 2.98, 3.73, 4.48, 5.23]
	var wave := _wave(rate, fixed)
	var constant := Analysis.analyze(wave, rate)
	var variable := Analysis.analyze(_wave(rate, changing), rate)
	var passed: bool = silent.beats.is_empty() and silent.bpm == 0.0 and silent.confidence == 0.0
	passed = passed and constant.beats.size() == fixed.size() and absf(constant.bpm - 120.0) < 1.0 and constant.confidence > 0.95
	passed = passed and absf(constant.offset_seconds - fixed[0]) <= 0.012
	passed = passed and variable.segments.size() == 2
	passed = passed and absf(variable.segments[1].time_seconds - 2.23) <= 0.012 and absf(variable.segments[1].bpm - 80.0) < 1.0

	var panel := PANEL.instantiate()
	tree.root.add_child(panel)
	panel.player.stream = wave
	panel.analyze_button.pressed.emit()
	passed = passed and panel.is_processing() and panel.analyze_button.disabled
	for index: int in 120:
		await tree.process_frame
		if not panel.is_processing():
			break
	passed = passed and panel.analysis_result.visible and panel.analysis_result.text.contains("120.0")
	var requested: Array = []
	panel.chart_requested.connect(func(stream: AudioStream, chart: RefCounted, _track_id: String) -> void: requested.append([stream, chart]))
	(panel.get_node("BeatmapEditor/Train") as Button).pressed.emit()
	passed = passed and requested.size() == 1 and requested[0][0] == wave and requested[0][1].events().size() == fixed.size()
	panel.queue_free()
	await tree.process_frame
	return passed


static func _wave(rate: int, beats: Array[float]) -> AudioStreamWAV:
	var pcm := PackedByteArray()
	pcm.resize(rate * 6 * 2)
	for beat: float in beats:
		var start := roundi(beat * rate)
		for index: int in roundi(0.035 * rate):
			pcm.encode_s16((start + index) * 2, 18_000 if index % 2 == 0 else -18_000)
	var audio := AudioStreamWAV.new()
	audio.format = AudioStreamWAV.FORMAT_16_BITS
	audio.mix_rate = rate
	audio.data = pcm
	return audio
