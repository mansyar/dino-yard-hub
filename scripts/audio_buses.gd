class_name AudioBuses
extends RefCounted

## Single source of truth for audio buses, default levels, and the
## shared stream preloads used by the hub and program station.
## Levels are gentle fixed defaults (plan Phase 2, P2.T2): the music
## bed sits well under voice and effects so words stay intelligible.

const MASTER_BUS := &"Master"
const MUSIC_BUS := &"Music"
const SFX_BUS := &"SFX"
const VOICE_BUS := &"Voice"

const DEFAULT_DB := {
	&"Master": 0.0,
	&"Music": -12.0,
	&"SFX": -6.0,
	&"Voice": 0.0,
}

const HUB_PAD: AudioStream = preload("res://audio/music/hub_pad.ogg")
const STATION_PAD: AudioStream = preload("res://audio/music/station_pad.ogg")
const WIGGLE_SFX: AudioStream = preload("res://audio/sfx/wiggle.ogg")
const TICK_SFX: AudioStream = preload("res://audio/sfx/tick.ogg")
const CHIME_SFX: AudioStream = preload("res://audio/sfx/chime.ogg")
const BONK_SFX: AudioStream = preload("res://audio/sfx/bonk.ogg")
const EGG_SFX: AudioStream = preload("res://audio/sfx/egg.ogg")
const GO_VOICE: AudioStream = preload("res://audio/voice/go.ogg")
const BONK_VOICE: AudioStream = preload("res://audio/voice/bonk.ogg")
const EGG_VOICE: AudioStream = preload("res://audio/voice/egg_found.ogg")
const PRESS_GO_VOICE: AudioStream = preload("res://audio/voice/press_go.ogg")


static func apply_buses() -> void:
	## Creates any missing buses and applies the gentle default levels.
	## Idempotent: safe to call from every scene entry point.
	for bus_name in [MASTER_BUS, MUSIC_BUS, SFX_BUS, VOICE_BUS]:
		var bus_idx := AudioServer.get_bus_index(bus_name)
		if bus_idx == -1:
			bus_idx = AudioServer.bus_count
			AudioServer.add_bus(bus_idx)
			AudioServer.set_bus_name(bus_idx, bus_name)
		AudioServer.set_bus_volume_db(bus_idx, float(DEFAULT_DB[bus_name]))
		AudioServer.set_bus_send(bus_idx, MASTER_BUS)


static func door_voice_stream(word: String) -> AudioStream:
	## The spoken door name for a hub door sign word, or null.
	match word:
		"PROGRAM":
			return preload("res://audio/voice/door_program.ogg")
		"TRUCKS":
			return preload("res://audio/voice/door_trucks.ogg")
		"SPACE":
			return preload("res://audio/voice/door_space.ogg")
		"FARM":
			return preload("res://audio/voice/door_farm.ogg")
		"DRIVE":
			return preload("res://audio/voice/door_drive.ogg")
		_:
			return null


static func make_looping(stream: AudioStream) -> AudioStream:
	## A copy of the stream set to loop the whole file. Copies so the
	## shared preload is never mutated by loop configuration.
	var copy: AudioStream = stream.duplicate()
	var ogg := copy as AudioStreamOggVorbis
	if ogg != null:
		# Ogg Vorbis loops the whole file via `loop`/`loop_offset`.
		ogg.loop = true
		ogg.loop_offset = 0.0
	return copy


static func ensure_player(
	parent: Node, player_name: StringName, bus_name: StringName
) -> AudioStreamPlayer:
	## Returns the child player with this name, creating it on the bus
	## when missing. Reuse keeps repeat scene builds from stacking
	## duplicate players.
	var existing := parent.get_node_or_null(NodePath(player_name)) as AudioStreamPlayer
	if existing != null:
		existing.bus = String(bus_name)
		return existing
	var player := AudioStreamPlayer.new()
	player.name = player_name
	player.bus = String(bus_name)
	parent.add_child(player)
	return player


static func play_on(player: AudioStreamPlayer, stream: AudioStream) -> void:
	## Assigns the stream and plays when inside the tree. Off-tree
	## rigs in tests only record the assignment.
	player.stream = stream
	if player.is_inside_tree():
		player.play()


static func play_named(
	parent: Node, player_name: StringName, bus_name: StringName, stream: AudioStream
) -> AudioStreamPlayer:
	## Ensures the buses, gets-or-creates the named player on the bus,
	## and plays the stream on it. Returns the player.
	apply_buses()
	var player := ensure_player(parent, player_name, bus_name)
	play_on(player, stream)
	return player


static func play_bonk_sounds(parent: Node, step: Dictionary) -> void:
	## Bonk SFX + voice when a run step is a bonk; silent otherwise.
	if not bool(step.get("is_bonk", false)):
		return
	play_named(parent, &"Sfx", SFX_BUS, BONK_SFX)
	play_named(parent, &"Voice", VOICE_BUS, BONK_VOICE)


static func begin_scene_audio(parent: Node, pad: AudioStream, voice_stream: AudioStream) -> void:
	## Scene-entry audio: start the looping pad on the Music bus and
	## speak the opening voice line once. Used by the station build.
	apply_buses()
	var music := ensure_player(parent, &"Music", MUSIC_BUS)
	music.stream = make_looping(pad)
	if parent.is_inside_tree() and not music.playing:
		music.play()
	play_named(parent, &"Voice", VOICE_BUS, voice_stream)
