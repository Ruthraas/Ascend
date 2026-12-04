extends RefCounted

const Grid = preload("res://audio/metronome_grid.gd")
const SAMPLE_RATE: int = 24_000
const PULSE_SAMPLES: int = 1_080


static func click() -> AudioStreamWAV:
	return _wave(_pulse())


static func timeline(grid: Grid, duration_seconds: int) -> AudioStreamWAV:
	var data := PackedByteArray()
	data.resize(duration_seconds * SAMPLE_RATE * 2)
	data.fill(0)
	var pulse := _pulse()
	for index: int in range(grid.beat_at(duration_seconds * 1_000_000 - 1) + 1):
		var offset := roundi(grid.beat_usec(index) * SAMPLE_RATE / 1_000_000.0)
		var length := mini(PULSE_SAMPLES, duration_seconds * SAMPLE_RATE - offset)
		for sample: int in length:
			data.encode_s16((offset + sample) * 2, pulse.decode_s16(sample * 2))
	return _wave(data)


static func _pulse() -> PackedByteArray:
	var data := PackedByteArray()
	data.resize(PULSE_SAMPLES * 2)
	for index: int in PULSE_SAMPLES:
		var phase := float(index) / PULSE_SAMPLES
		var seconds := float(index) / SAMPLE_RATE
		var envelope := sin(PI * phase) * exp(-8.0 * phase)
		var sample := 0.45 * envelope * sin(TAU * 1050.0 * seconds)
		data.encode_s16(index * 2, roundi(sample * 32767.0))
	return data


static func _wave(data: PackedByteArray) -> AudioStreamWAV:
	var stream := AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = SAMPLE_RATE
	stream.data = data
	return stream
