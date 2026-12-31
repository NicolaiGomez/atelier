extends RefCounted

static func chime(frequencies: Array, duration: float = 0.20) -> AudioStreamWAV:
	var stream := AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = 22050
	stream.stereo = false
	var data := PackedByteArray()
	var samples := int(duration * 22050.0)
	data.resize(samples * 2)
	for i in range(samples):
		var t := float(i) / 22050.0
		var envelope := minf(1.0, t * 100.0) * pow(maxf(0.0, 1.0 - t / duration), 2.0)
		var value := 0.0
		for hz in frequencies:
			value += sin(TAU * float(hz) * t)
		value = value / maxf(1.0, float(frequencies.size())) * envelope
		data.encode_s16(i * 2, int(value * 5000.0))
	stream.data = data
	return stream
