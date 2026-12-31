extends SceneTree
## junta as faixas de /tmp/vozes num arquivo só por motor: audio/motor/real/<voz>.res (um AudioStreamSynchronized: com o pé, sem o pé, ...)
func _init() -> void:
	var j: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("/tmp/vozes/vozes.json"))
	for v in j:
		var st := AudioStreamSynchronized.new()
		st.stream_count = j[v].size() * 2
		var giros := PackedFloat32Array()
		for i in j[v].size():
			var g := int(j[v][i])
			giros.append(g)
			for q in 2:
				var w := AudioStreamWAV.new()
				w.format = AudioStreamWAV.FORMAT_16_BITS
				w.mix_rate = 44100
				w.data = FileAccess.get_file_as_bytes("/tmp/vozes/%s_%s_%d.raw" % [v, ["on", "off"][q], g])
				w.loop_mode = AudioStreamWAV.LOOP_FORWARD
				w.loop_begin = 0
				w.loop_end = w.data.size() / 2
				st.set_sync_stream(i * 2 + q, w)
				st.set_sync_stream_volume(i * 2 + q, -60.0)
		st.set_meta("giros", giros)
		var p := "res://audio/motor/real/%s.res" % v
		print(v, " ", ResourceSaver.save(st, p, ResourceSaver.FLAG_COMPRESS), " ", giros)
	quit()
