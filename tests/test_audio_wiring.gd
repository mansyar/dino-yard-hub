extends GdToolsTest

## Hub and station audio wiring (Phase 2): the hub pad loops on the
## Music bus, a locked-door wiggle ticks the wiggle SFX, selecting a
## door speaks its name once per selection change, and the station
## ticks card cycles, chimes GO with the spoken word, bonks, and
## celebrates the egg — all assigned to players off-tree so headless
## tests observe the wiring without playback devices.

const STATION_SCENE_PATH := "res://scenes/program_a_dino.tscn"


func _player(parent: Node, player_name: String) -> AudioStreamPlayer:
	return parent.get_node_or_null(player_name) as AudioStreamPlayer


func _build_station() -> ProgramStation:
	ProgramCards.reset_session_unlocks_for_tests()
	var packed := load(STATION_SCENE_PATH) as PackedScene
	assert_not_null(packed, "the station scene must load")
	if packed == null:
		return null
	var station := packed.instantiate() as ProgramStation
	assert_not_null(station, "the station scene root must carry ProgramStation")
	if station == null:
		return null
	station.build_station()
	return station


func _press_go(station: ProgramStation) -> void:
	assert_eq(
		str(station.cards_state.focused_target().get("kind", "")),
		"card",
		"helper expects focus on a card slot before GO"
	)
	assert_true(
		station.move_focus(station.cards_state.slot_count), "focus must move from cards to GO"
	)
	var result := station.activate_focused()
	assert_eq(str(result.get("action", "")), "go", "pressing GO must start the run")
	assert_true(station.is_running(), "the run must be playing after GO")


func test_hub_build_starts_looping_music_player() -> void:
	var hub := Hub.new()
	hub._ready()
	var music := _player(hub, Hub.MUSIC_PLAYER_NODE)
	assert_not_null(music, "building the hub must create its music player")
	if music != null:
		assert_eq(music.bus, "Music", "hub music must route to the Music bus")
		var stream := music.stream as AudioStreamOggVorbis
		assert_not_null(stream, "hub music must be the pad stream")
		assert_true(stream.loop, "hub music must loop the whole pad")
	hub.free()


func test_hub_locked_door_wiggle_plays_wiggle_sfx() -> void:
	var hub := Hub.new()
	hub._ready()
	var door := hub.doors[1]
	assert_false(door.is_open(), "the wiring rig needs a locked door")
	assert_true(
		hub.interact_with_nearest_door(door.position), "interacting at a locked door must respond"
	)
	var sfx := _player(hub, Hub.SFX_PLAYER_NODE)
	assert_not_null(sfx, "a locked-door wiggle must create the SFX player")
	if sfx != null:
		assert_eq(sfx.bus, "SFX", "the wiggle must route to the SFX bus")
		assert_true(sfx.stream == AudioBuses.WIGGLE_SFX, "the wiggle must play the wiggle SFX")
	hub.free()


func test_hub_door_selection_speaks_name_once_per_change() -> void:
	var hub := Hub.new()
	hub._ready()
	var door := hub.doors[2]
	hub.refresh_door_highlights(door.position)
	assert_eq(hub._spoken_door_word, "SPACE", "selecting the SPACE door must speak its name")
	var voice := _player(hub, Hub.VOICE_PLAYER_NODE)
	assert_not_null(voice, "a door selection must create the voice player")
	if voice != null:
		assert_eq(voice.bus, "Voice", "door names must route to the Voice bus")
		assert_true(
			voice.stream == AudioBuses.door_voice_stream("SPACE"),
			"the voice player must hold the SPACE door clip"
		)
	hub.refresh_door_highlights(Vector3(100.0, 0.0, 100.0))
	assert_eq(hub._spoken_door_word, "", "leaving every door must reset the spoken name")
	hub.free()


func test_station_build_starts_music_and_speaks_press_go() -> void:
	var station := _build_station()
	if station == null:
		return
	var music := _player(station, "Music")
	assert_not_null(music, "building the station must create its music player")
	if music != null:
		assert_eq(music.bus, "Music", "station music must route to the Music bus")
		var stream := music.stream as AudioStreamOggVorbis
		assert_not_null(stream, "station music must be the pad stream")
		assert_true(stream.loop, "station music must loop the whole pad")
	var voice := _player(station, "Voice")
	assert_not_null(voice, "building the station must create its voice player")
	if voice != null:
		assert_true(
			voice.stream == AudioBuses.PRESS_GO_VOICE,
			"building the station must speak the press-GO prompt once"
		)
	station.free()


func test_station_card_cycle_ticks() -> void:
	var station := _build_station()
	if station == null:
		return
	var result := station.activate_focused()
	assert_eq(str(result.get("action", "")), "cycle", "pressing a focused card must cycle it")
	var sfx := _player(station, "Sfx")
	assert_not_null(sfx, "a card cycle must create the SFX player")
	if sfx != null:
		assert_true(sfx.stream == AudioBuses.TICK_SFX, "a card cycle must tick")
	station.free()


func test_station_go_chimes_and_speaks_go() -> void:
	var station := _build_station()
	if station == null:
		return
	_press_go(station)
	var sfx := _player(station, "Sfx")
	assert_not_null(sfx, "GO must create the SFX player")
	if sfx != null:
		assert_true(sfx.stream == AudioBuses.CHIME_SFX, "GO must chime")
	var voice := _player(station, "Voice")
	assert_not_null(voice, "GO must create the voice player")
	if voice != null:
		assert_true(voice.stream == AudioBuses.GO_VOICE, "GO must speak the GO word")
	station.free()


func test_station_first_step_bonk_plays_after_go() -> void:
	var station := _build_station()
	if station == null:
		return
	station._lesson = {
		"start_tile": Vector2i(0, 0),
		"start_heading": ProgramExecutor.Heading.NORTH,
		"path_tiles": [Vector2i(0, 0)],
		"egg_tile": Vector2i(9, 9),
		"log_tiles": [],
	}
	_press_go(station)
	var sfx := _player(station, "Sfx")
	assert_not_null(sfx, "GO must create the SFX player")
	if sfx != null:
		assert_true(sfx.stream == AudioBuses.CHIME_SFX, "GO must chime before the bonk")
	var voice := _player(station, "Voice")
	assert_not_null(voice, "GO must create the voice player")
	if voice != null:
		assert_true(voice.stream == AudioBuses.GO_VOICE, "GO must speak before the bonk")
	station.advance_run(ProgramStation.STEP_DURATION)
	if sfx != null:
		assert_true(sfx.stream == AudioBuses.BONK_SFX, "the step-0 bonk must play after GO")
	if voice != null:
		assert_true(voice.stream == AudioBuses.BONK_VOICE, "the step-0 bonk must speak after GO")
	station.free()


func test_station_bonk_plays_bonk_sfx_and_voice() -> void:
	var station := _build_station()
	if station == null:
		return
	_press_go(station)
	station.advance_run(
		ProgramStation.STEP_DURATION * 8.0 + ProgramStation.CELEBRATE_DURATION + 1.0
	)
	assert_true(station.select_lesson(2), "lesson 2 must unlock after the lesson 1 egg")
	_press_go(station)
	station.advance_run(ProgramStation.STEP_DURATION * 2.0)
	assert_eq(station.active_card_index(), 2, "the third lesson-2 step must be the bonk")
	var sfx := _player(station, "Sfx")
	assert_not_null(sfx, "a bonk must create the SFX player")
	if sfx != null:
		assert_true(sfx.stream == AudioBuses.BONK_SFX, "a bonk must play the bonk SFX")
	var voice := _player(station, "Voice")
	assert_not_null(voice, "a bonk must create the voice player")
	if voice != null:
		assert_true(voice.stream == AudioBuses.BONK_VOICE, "a bonk must speak the bonk word")
	station.free()


func test_station_egg_celebration_plays_egg_sfx_and_voice() -> void:
	var station := _build_station()
	if station == null:
		return
	_press_go(station)
	station.advance_run(ProgramStation.STEP_DURATION * 3.0)
	assert_eq(station.run_state(), "celebrate", "reaching the egg must start the celebration")
	var sfx := _player(station, "Sfx")
	assert_not_null(sfx, "the egg must create the SFX player")
	if sfx != null:
		assert_true(sfx.stream == AudioBuses.EGG_SFX, "the egg must play the egg SFX")
	var voice := _player(station, "Voice")
	assert_not_null(voice, "the egg must create the voice player")
	if voice != null:
		assert_true(voice.stream == AudioBuses.EGG_VOICE, "the egg must speak the egg-found words")
	station.free()
