extends RefCounted

const MAX_BYTES: int = 32 * 1024 * 1024


static func load_audio(path: String) -> Dictionary:
	var extension := path.get_extension().to_lower()
	if extension not in ["mp3", "wav", "ogg"]:
		return {"status": "RHYTHM_AUDIO_FORMAT"}
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		return {"status": "RHYTHM_AUDIO_UNREADABLE"}
	var length := file.get_length()
	if length == 0 or length > MAX_BYTES:
		return {"status": "RHYTHM_AUDIO_SIZE"}
	var bytes := file.get_buffer(length)
	file.close()
	if bytes.size() != length:
		return {"status": "RHYTHM_AUDIO_UNREADABLE"}

	if not _matches_header(bytes, extension):
		return {"status": "RHYTHM_AUDIO_INVALID"}
	var stream: AudioStream
	match extension:
		"mp3":
			stream = AudioStreamMP3.load_from_buffer(bytes)
		"wav":
			stream = AudioStreamWAV.load_from_buffer(bytes)
		"ogg":
			stream = AudioStreamOggVorbis.load_from_buffer(bytes)
	if stream == null or not is_finite(stream.get_length()) or stream.get_length() <= 0.0:
		return {"status": "RHYTHM_AUDIO_INVALID"}
	var hash := HashingContext.new()
	hash.start(HashingContext.HASH_SHA256)
	hash.update(bytes)
	return {"status": "", "stream": stream, "track_id": hash.finish().hex_encode()}


static func _matches_header(bytes: PackedByteArray, extension: String) -> bool:
	if bytes.size() < 12:
		return false
	match extension:
		"wav":
			return bytes.slice(0, 4).get_string_from_ascii() == "RIFF" and bytes.slice(8, 12).get_string_from_ascii() == "WAVE"
		"ogg":
			return bytes.slice(0, 4).get_string_from_ascii() == "OggS"
		"mp3":
			return bytes.slice(0, 3).get_string_from_ascii() == "ID3" or (bytes[0] == 0xff and (bytes[1] & 0xe0) == 0xe0)
	return false