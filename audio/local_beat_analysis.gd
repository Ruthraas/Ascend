extends RefCounted

const MAX_SECONDS: float = 180.0
const WINDOW_SECONDS: float = 0.01
const MIN_INTERVAL: float = 0.25
const MAX_INTERVAL: float = 1.0
const TEMPO_CHANGE: float = 0.12


static func analyze(stream: AudioStream, mix_rate: float) -> Dictionary:
	var beats: Array[float] = []
	if stream == null or mix_rate <= 0.0:
		return _report(beats, 0.0)
	var playback := stream.instantiate_playback()
	if playback == null:
		return _report(beats, 0.0)
	var duration := minf(stream.get_length(), MAX_SECONDS)
	var remaining := ceili(duration * mix_rate)
	var window := maxi(1, roundi(mix_rate * WINDOW_SECONDS))
	var elapsed_frames := 0
	var count := 0
	var energy := 0.0
	var previous := 0.0
	var baseline := 0.0
	playback.start()
	while remaining > 0:
		var stereo := playback.mix_audio(1.0, mini(remaining, 4096))
		if stereo.is_empty():
			break
		remaining -= stereo.size()
		for frame: Vector2 in stereo:
			energy += frame.length_squared() * 0.5
			count += 1
			elapsed_frames += 1
			if count < window:
				continue
			var rms := sqrt(energy / window)
			var rise := rms - previous
			var time := (elapsed_frames - window) / mix_rate
			if rise > maxf(0.008, 2.0 * baseline) and (beats.is_empty() or time - beats[-1] >= 0.18):
				beats.append(time)
			baseline = 0.92 * baseline + 0.08 * maxf(0.0, rise)
			previous = rms
			count = 0
			energy = 0.0
	playback.stop()
	return _report(beats, duration)


static func _report(beats: Array[float], duration: float) -> Dictionary:
	var intervals: Array[float] = []
	for index: int in range(1, beats.size()):
		var interval := beats[index] - beats[index - 1]
		intervals.append(interval if interval >= MIN_INTERVAL and interval <= MAX_INTERVAL else -1.0)
	var valid := intervals.filter(func(interval: float) -> bool: return interval > 0.0)
	var bpm := 0.0
	var confidence := 0.0
	if valid.size() >= 3:
		var median := _median(valid)
		bpm = 60.0 / median
		var agreeing := 0
		for interval: float in valid:
			if absf(interval - median) <= median * TEMPO_CHANGE:
				agreeing += 1
		confidence = float(agreeing) / intervals.size()
	return {
		"beats": beats,
		"offset_seconds": beats[0] if not beats.is_empty() else null,
		"bpm": bpm,
		"confidence": confidence,
		"segments": _tempo_changes(beats, intervals),
		"duration_seconds": duration,
	}


static func _tempo_changes(beats: Array[float], intervals: Array[float]) -> Array[Dictionary]:
	var segments: Array[Dictionary] = []
	var reference := 0.0
	for index: int in range(intervals.size() - 2):
		var window := intervals.slice(index, index + 3)
		var median := _median(window)
		if median <= 0.0 or window.min() <= 0.0 or float(window.max()) - float(window.min()) > median * TEMPO_CHANGE:
			continue
		if reference == 0.0 or absf(median - reference) > reference * TEMPO_CHANGE:
			segments.append({"time_seconds": beats[index], "bpm": 60.0 / median})
			reference = median
	return segments


static func _median(values: Array) -> float:
	var sorted := values.duplicate()
	sorted.sort()
	var middle := sorted.size() >> 1
	return sorted[middle] if sorted.size() % 2 else (sorted[middle - 1] + sorted[middle]) * 0.5
