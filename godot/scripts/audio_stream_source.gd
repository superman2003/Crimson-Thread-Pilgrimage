extends RefCounted
## Source checkouts keep raw audio; desktop PCKs keep imported AudioStreams.
## Each load returns an independent stream so loop variants cannot share flags.

const RIFF_MAGIC := 0x46464952 # "RIFF" little-endian
const WAVE_MAGIC := 0x45564157 # "WAVE" little-endian
const FMT_MAGIC := 0x20746D66 # "fmt " little-endian
const DATA_MAGIC := 0x61746164 # "data" little-endian

static func exists(path: String) -> bool:
    return not path.is_empty() and (FileAccess.file_exists(path) or ResourceLoader.exists(path, "AudioStream"))

static func load_stream(path: String) -> AudioStream:
    if path.is_empty():
        return null
    # An engine-native AudioStream resource keeps encoded packets intact in
    # both the checkout and the desktop PCK.
    if path.ends_with(".tres"):
        return _load_imported(path)
    if path.ends_with(".wav"):
        # Imported/PCK environments load the imported AudioStreamWAV resource
        # (duplicated per load to isolate loop flags); unimported source
        # checkouts parse standard PCM WAV directly or fall back gracefully.
        var imported := _load_imported(path)
        if imported != null:
            return imported
        if FileAccess.file_exists(path):
            return _load_raw_wav(path)
        return null
    if path.ends_with(".ogg"):
        if FileAccess.file_exists(path):
            var raw_ogg := AudioStreamOggVorbis.load_from_file(path)
            if raw_ogg != null:
                return raw_ogg
        return _load_imported(path)
    return null

static func _load_imported(path: String) -> AudioStream:
    if not ResourceLoader.exists(path, "AudioStream"):
        return null
    var imported := ResourceLoader.load(path, "AudioStream") as AudioStream
    return imported.duplicate() as AudioStream if imported != null else null

static func _load_raw_wav(path: String) -> AudioStreamWAV:
    var bytes := FileAccess.get_file_as_bytes(path)
    if bytes.size() < 12 or bytes.decode_u32(0) != RIFF_MAGIC or bytes.decode_u32(8) != WAVE_MAGIC:
        return null
    var parsed := _parse_pcm_wav_bytes(bytes)
    if parsed != null:
        return parsed
    return AudioStreamWAV.load_from_file(path)

static func _parse_pcm_wav_bytes(bytes: PackedByteArray) -> AudioStreamWAV:
    if bytes.size() < 44 or bytes.decode_u32(0) != RIFF_MAGIC or bytes.decode_u32(8) != WAVE_MAGIC:
        return null
    var audio_format := 0
    var channels := 0
    var sample_rate := 0
    var bits_per_sample := 0
    var has_fmt := false
    var pcm_data := PackedByteArray()
    var has_data := false
    var offset := 12
    while offset + 8 <= bytes.size():
        var chunk_id := bytes.decode_u32(offset)
        var chunk_size := bytes.decode_u32(offset + 4)
        var data_start := offset + 8
        var data_end := data_start + chunk_size
        if chunk_size < 0 or data_end > bytes.size():
            return null
        if chunk_id == FMT_MAGIC and chunk_size >= 16:
            audio_format = bytes.decode_u16(data_start)
            if audio_format == 0xFFFE and chunk_size >= 40:
                audio_format = bytes.decode_u16(data_start + 24)
            channels = bytes.decode_u16(data_start + 2)
            sample_rate = bytes.decode_u32(data_start + 4)
            bits_per_sample = bytes.decode_u16(data_start + 14)
            has_fmt = true
        elif chunk_id == DATA_MAGIC:
            pcm_data = bytes.slice(data_start, data_end)
            has_data = true
        offset = data_end + (chunk_size & 1)
    if not has_fmt or not has_data or audio_format != 1:
        return null
    if (channels != 1 and channels != 2) or (bits_per_sample != 8 and bits_per_sample != 16) or sample_rate <= 0:
        return null
    var frame_bytes := (2 if bits_per_sample == 16 else 1) * channels
    if pcm_data.size() < frame_bytes:
        return null
    var usable_size := pcm_data.size() - (pcm_data.size() % frame_bytes)
    if usable_size != pcm_data.size():
        pcm_data = pcm_data.slice(0, usable_size)
    if bits_per_sample == 8:
        # Standard WAV stores 8-bit PCM as unsigned [0..255]; AudioStreamWAV expects signed [-128..127].
        for index in pcm_data.size():
            pcm_data[index] = pcm_data[index] ^ 0x80
    var wav := AudioStreamWAV.new()
    wav.format = AudioStreamWAV.FORMAT_16_BITS if bits_per_sample == 16 else AudioStreamWAV.FORMAT_8_BITS
    wav.mix_rate = sample_rate
    wav.stereo = channels == 2
    wav.data = pcm_data
    wav.loop_mode = AudioStreamWAV.LOOP_DISABLED
    return wav
