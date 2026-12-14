extends GdToolsTest

## Audio buses and shared streams (Phase 2): apply_buses() creates the
## Master/Music/SFX/Voice buses with the fixed gentle defaults and is
## idempotent; every shared preload loads; the music pads loop via
## copies so the preloads stay untouched; door voice streams map from
## sign words; player helpers create-or-reuse and only play in-tree.


func _player(parent: Node, player_name: String) -> AudioStreamPlayer:
	return parent.get_node_or_null(player_name) as AudioStreamPlayer


func test_apply_buses_creates_buses_with_gentle_defaults() -> void:
	AudioBuses.apply_buses()
	for bus_name in [
		AudioBuses.MASTER_BUS, AudioBuses.MUSIC_BUS, AudioBuses.SFX_BUS, AudioBuses.VOICE_BUS
	]:
		var bus_idx := AudioServer.get_bus_index(bus_name)
		assert_true(bus_idx >= 0, "bus %s must exist after apply_buses" % bus_name)
		assert_eq(
			String(AudioServer.get_bus_send(bus_idx)),
			"Master",
			"bus %s must send to Master" % bus_name
		)
	assert_almost_eq(
		AudioServer.get_bus_volume_db(AudioServer.get_bus_index(AudioBuses.MASTER_BUS)),
		0.0,
		0.01,
		"Master must sit at unity gain"
	)
	assert_almost_eq(
		AudioServer.get_bus_volume_db(AudioServer.get_bus_index(AudioBuses.MUSIC_BUS)),
		-12.0,
		0.01,
		"Music must sit 12 dB under unity so words stay clear"
	)
	assert_almost_eq(
		AudioServer.get_bus_volume_db(AudioServer.get_bus_index(AudioBuses.SFX_BUS)),
		-6.0,
		0.01,
		"SFX must sit 6 dB under unity"
	)
	assert_almost_eq(
		AudioServer.get_bus_volume_db(AudioServer.get_bus_index(AudioBuses.VOICE_BUS)),
		0.0,
		0.01,
		"Voice must sit at unity gain"
	)


func test_apply_buses_is_idempotent() -> void:
	AudioBuses.apply_buses()
	var count := AudioServer.bus_count
	AudioBuses.apply_buses()
	assert_eq(AudioServer.bus_count, count, "a second apply_buses must not add buses again")


func test_shared_streams_all_load() -> void:
	for stream in [
		AudioBuses.HUB_PAD,
		AudioBuses.STATION_PAD,
		AudioBuses.WIGGLE_SFX,
		AudioBuses.TICK_SFX,
		AudioBuses.CHIME_SFX,
		AudioBuses.BONK_SFX,
		AudioBuses.EGG_SFX,
		AudioBuses.GO_VOICE,
		AudioBuses.BONK_VOICE,
		AudioBuses.EGG_VOICE,
		AudioBuses.PRESS_GO_VOICE,
	]:
		assert_not_null(stream, "every shared audio preload must load")


func test_music_pads_loop_via_copies() -> void:
	for pad in [AudioBuses.HUB_PAD, AudioBuses.STATION_PAD]:
		var looping := AudioBuses.make_looping(pad) as AudioStreamOggVorbis
		assert_not_null(looping, "the looping pad copy must be an Ogg Vorbis stream")
		assert_true(looping.loop, "the pad copy must loop over the whole file")
		var original := pad as AudioStreamOggVorbis
		assert_false(original.loop, "make_looping must not mutate the shared preload")


func test_door_voice_stream_maps_sign_words() -> void:
	for word in ["PROGRAM", "TRUCKS", "SPACE", "FARM", "DRIVE"]:
		assert_not_null(
			AudioBuses.door_voice_stream(word), "door %s must have a spoken name clip" % word
		)
	assert_null(AudioBuses.door_voice_stream("NOPE"), "unknown words must map to no clip")


func test_ensure_player_creates_once_on_the_bus() -> void:
	var parent := Node.new()
	var first := AudioBuses.ensure_player(parent, &"Fx", AudioBuses.MUSIC_BUS)
	assert_eq(first.bus, "Music", "a created player must route to the requested bus")
	var second := AudioBuses.ensure_player(parent, &"Fx", AudioBuses.MUSIC_BUS)
	assert_true(first == second, "ensure_player must reuse the existing player")
	assert_eq(parent.get_child_count(), 1, "reuse must not stack duplicate players")
	var third := AudioBuses.ensure_player(parent, &"Fx", AudioBuses.SFX_BUS)
	assert_true(first == third, "reuse with another bus must keep the same player")
	assert_eq(third.bus, "SFX", "reuse must apply the newly requested bus")
	assert_eq(parent.get_child_count(), 1, "bus-changing reuse must not stack duplicates")
	parent.free()


func test_play_on_assigns_stream_off_tree_without_playing() -> void:
	var player := AudioStreamPlayer.new()
	AudioBuses.play_on(player, AudioBuses.TICK_SFX)
	assert_true(player.stream == AudioBuses.TICK_SFX, "play_on must assign the stream")
	assert_false(player.playing, "an off-tree player must not start playback")
	player.free()
